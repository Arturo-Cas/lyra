# ==============================================================================
# SCRIPT DE EFECTO: EfectoQuemadura.gd
# ==============================================================================
# Efecto de daño por tiempo (DoT) en el héroe quemado por Nexo Ígneo.
# ==============================================================================
extends Node

var tiempo_acumulado: float = 0.0
var heroe_padre: Node2D = null
var particulas_humo: CPUParticles2D = null

func _ready() -> void:
	heroe_padre = get_parent() as Node2D
	if heroe_padre == null:
		queue_free()
		return
	
	# Tinte rojizo leve al héroe mientras está quemándose
	if "modulate" in heroe_padre:
		heroe_padre.modulate = Color(1.4, 0.7, 0.7, 1.0)
	
	particulas_humo = CPUParticles2D.new()
	particulas_humo.amount = 8
	particulas_humo.lifetime = 0.6
	particulas_humo.direction = Vector2(0, -1)
	particulas_humo.spread = 20.0
	particulas_humo.initial_velocity_min = 20.0
	particulas_humo.initial_velocity_max = 40.0
	particulas_humo.color = Color(1.0, 0.4, 0.1, 0.8)
	heroe_padre.add_child(particulas_humo)

func _process(delta: float) -> void:
	if heroe_padre == null or not is_instance_valid(heroe_padre):
		queue_free()
		return
	
	var tiempo_restante: float = get_meta("tiempo_restante", 0.0) - delta
	set_meta("tiempo_restante", tiempo_restante)
	
	tiempo_acumulado += delta
	if tiempo_acumulado >= 0.5: # Daño cada medio segundo
		tiempo_acumulado = 0.0
		var dano_tick: float = get_meta("dano_seg", 6.0) * 0.5
		if heroe_padre.has_method("recibir_dano"):
			heroe_padre.recibir_dano(dano_tick, null)
	
	if tiempo_restante <= 0.0:
		_finalizar()

func _finalizar() -> void:
	if heroe_padre != null and is_instance_valid(heroe_padre):
		if "modulate" in heroe_padre:
			heroe_padre.modulate = Color(1, 1, 1, 1)
	if particulas_humo != null and is_instance_valid(particulas_humo):
		particulas_humo.queue_free()
	queue_free()
