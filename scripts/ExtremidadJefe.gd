extends CharacterBody2D

## ExtremidadJefe.gd
##
## Representa una extremidad o parte atacable del Jefe Final (Nihil-Genome):
## - Compatible con la detección de enemigos de Heroe.gd (`vida_actual > 0`, `recibir_dano`)
## - Permite ser seleccionada manualmente con clic izquierdo (`_input_event`)
## - Transmite el daño recibido al controlador central JefeFinalNihil.gd

@export var nombre_extremidad: String = "Garra" # "Garra", "Tentaculo" u "Ojo"
@export var vida_maxima: float = 1000.0
var vida_actual: float = 1000.0
var es_extremidad_jefe: bool = true

var jefe_padre: Node2D = null

func _ready() -> void:
	vida_actual = vida_maxima
	add_to_group("enemigos")
	input_pickable = true
	
	# Buscar el controlador de jefe (padre directo o en jerarquía)
	if get_parent() is Node2D and get_parent().has_method("recibir_dano_extremidad"):
		jefe_padre = get_parent()
	elif get_parent() != null and get_parent().get_parent() is Node2D and get_parent().get_parent().has_method("recibir_dano_extremidad"):
		jefe_padre = get_parent().get_parent()

func recibir_dano(cantidad: float, _atacante = null) -> void:
	if vida_actual <= 0.0:
		return
	
	vida_actual = max(0.0, vida_actual - cantidad)
	print("[ExtremidadJefe] ", nombre_extremidad, " recibió ", cantidad, " daño. Vida restante: ", vida_actual)
	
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
		jefe_padre.recibir_dano_extremidad(nombre_extremidad, cantidad, vida_actual)
	
	if vida_actual <= 0.0:
		if is_in_group("enemigos"):
			remove_from_group("enemigos")

func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		print("[ExtremidadJefe] Jugador marcó manualmente como objetivo a: ", nombre_extremidad)
		var gestor = get_node_or_null("/root/GestorGlobal")
		if gestor != null and gestor.has_method("fijar_objetivo_marcado"):
			gestor.fijar_objetivo_marcado(self)
		elif gestor != null and "objetivo_enemigo_marcado" in gestor:
			gestor.objetivo_enemigo_marcado = self
