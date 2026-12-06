extends Area2D

# Proyectil de rayo rojo disparado por los ojos flotantes de Xeno-Cyst
@export var velocidad: float = 480.0
@export var dano: float = 16.0
var direccion: Vector2 = Vector2.RIGHT
var objetivo_es_muro: bool = false
var distancia_max: float = 700.0
var distancia_recorrida: float = 0.0

@onready var linea: Line2D = $Line2D

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # Capa de héroes y aliados
	body_entered.connect(_al_impactar)
	area_entered.connect(_al_impactar_area)

func disparar(origen: Vector2, dir: Vector2, dano_in: float, hacia_muro: bool = false) -> void:
	global_position = origen
	direccion = dir.normalized()
	rotation = direccion.angle()
	dano = dano_in
	objetivo_es_muro = hacia_muro

func _physics_process(delta: float) -> void:
	var g_cr := get_node_or_null("/root/GestorGlobal")
	if g_cr != null and "crono_desatada_activa" in g_cr and bool(g_cr.get("crono_desatada_activa")):
		delta *= 0.22
	var paso: Vector2 = direccion * velocidad * delta
	global_position += paso
	distancia_recorrida += paso.length()
	if distancia_recorrida >= distancia_max:
		queue_free()

func _al_impactar(body: Node) -> void:
	if body == null or not is_instance_valid(body):
		return
	if body.is_in_group("enemigos"):
		return
	if body.has_method("recibir_dano"):
		body.recibir_dano(dano)
		_efecto_impacto()
		queue_free()

func _al_impactar_area(area: Area2D) -> void:
	if area == null or not is_instance_valid(area):
		return
	if area.is_in_group("muro") or (area.name.to_lower().find("muro") != -1):
		if area.has_method("recibir_dano"):
			area.recibir_dano(dano)
			_efecto_impacto()
			queue_free()

func _efecto_impacto() -> void:
	# Pequeño flash de impacto rojo
	var flash = Polygon2D.new()
	flash.polygon = PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
	flash.color = Color(1.5, 0.2, 0.2, 0.9)
	flash.global_position = global_position
	get_parent().add_child(flash)
	var tw = flash.create_tween()
	tw.tween_property(flash, "scale", Vector2(1.8, 1.8), 0.15)
	tw.parallel().tween_property(flash, "modulate:a", 0.0, 0.15)
	tw.tween_callback(flash.queue_free)
