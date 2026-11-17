# ==============================================================================
# SCRIPT DEL PROYECTIL FLECHA DE MERCURIO: ProyectilFlechaMercurio.gd
# ==============================================================================
# Flecha líquida disparada por los arqueros de mercurio apostados en el Muro.
# Viaja hacia el enemigo objetivo e inflige daño al colisionar.
# ==============================================================================
extends Area2D

@export var velocidad_vuelo: float = 460.0
@export var distancia_maxima: float = 700.0
@export var dano_impacto: float = 14.0

var direccion_vuelo: Vector2 = Vector2.DOWN
var distancia_recorrida: float = 0.0

@onready var sprite_flecha: Sprite2D = $SpriteFlecha

func _ready() -> void:
	collision_layer = 0
	collision_mask = 4 # Capa 3 de Enemigos
	body_entered.connect(_al_entrar_cuerpo)

func inicializar(origen: Vector2, direccion: Vector2, dano: float = 14.0) -> void:
	global_position = origen
	direccion_vuelo = direccion.normalized()
	dano_impacto = dano
	rotation = direccion_vuelo.angle()

func _physics_process(delta: float) -> void:
	var avance: float = velocidad_vuelo * delta
	global_position += direccion_vuelo * avance
	distancia_recorrida += avance

	if distancia_recorrida >= distancia_maxima:
		queue_free()

func _al_entrar_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo == null or cuerpo.is_queued_for_deletion():
		return

	if cuerpo.is_in_group("enemigos") or cuerpo.has_method("recibir_dano"):
		if cuerpo.has_method("recibir_dano"):
			cuerpo.recibir_dano(dano_impacto)
		_crear_salpicadura_mercurio(global_position)
		queue_free()

func _crear_salpicadura_mercurio(pos: Vector2) -> void:
	# Efecto visual rápido de salpicadura metálica plateada con fade out rápido y eliminación garantizada
	var parent_nodo = get_parent()
	if parent_nodo == null:
		return

	var particula = Sprite2D.new()
	particula.texture = sprite_flecha.texture if sprite_flecha != null else null
	particula.global_position = pos
	particula.rotation = rotation
	particula.scale = Vector2(0.8, 0.8)
	particula.modulate = Color(1.2, 1.3, 1.5, 0.9)
	parent_nodo.add_child(particula)

	var tw = particula.create_tween()
	tw.tween_property(particula, "scale", Vector2(1.4, 0.1), 0.12)
	tw.parallel().tween_property(particula, "modulate:a", 0.0, 0.12)
	tw.tween_callback(particula.queue_free)
