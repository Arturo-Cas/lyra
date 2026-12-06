# ==============================================================================
# SCRIPT DEL PROYECTIL DE ESPINA: ProyectilEspinaEspiculo.gd
# ==============================================================================
# Proyectil lineal rápido lanzado por Espículo en ráfagas:
# - En cruz (4 proyectiles)
# - En diagonal (4 proyectiles)
# Al chocar con un héroe o agotar su vida útil, inflige daño y desaparece.
# ==============================================================================
extends Area2D

@export var velocidad: float = 170.0
@export var dano: float = 14.0
@export var tiempo_vida_max: float = 4.0

var direccion: Vector2 = Vector2.RIGHT
var tiempo_vida: float = 0.0
var entidad_dueno: Node = null

func inicializar(dir: Vector2, dano_ataque: float, dueno: Node = null) -> void:
	direccion = dir.normalized()
	rotation = direccion.angle()
	dano = dano_ataque
	entidad_dueno = dueno

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	var g_cr := get_node_or_null("/root/GestorGlobal")
	if g_cr != null and "crono_desatada_activa" in g_cr and bool(g_cr.get("crono_desatada_activa")):
		delta *= 0.22
	global_position += direccion * velocidad * delta
	tiempo_vida += delta
	if tiempo_vida >= tiempo_vida_max:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if entidad_dueno != null and is_instance_valid(entidad_dueno) and body == entidad_dueno:
		return
	
	# Daño a héroe
	if body.is_in_group("heroes") or body.name in ["Lyra", "Phagos", "Aura"] or body.has_method("recibir_dano"):
		if body.has_method("recibir_dano"):
			var dueno_valido = entidad_dueno if (entidad_dueno != null and is_instance_valid(entidad_dueno)) else null
			body.recibir_dano(dano, dueno_valido)
			_crear_efecto_impacto()
		queue_free()

func _crear_efecto_impacto() -> void:
	# Destello / partículas simples al impactar
	pass
