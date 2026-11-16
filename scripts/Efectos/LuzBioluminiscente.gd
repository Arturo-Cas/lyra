# ==============================================================================
# SCRIPT DE LUZ BIOLUMINISCENTE: LuzBioluminiscente.gd
# ==============================================================================
# Produce un parpadeo orgánico bien perceptible y rítmico, alternando
# picos brillantes con bajadas de intensidad para que se note claramente el destello.
# ==============================================================================
extends PointLight2D

@export var energia_base: float = 1.3
@export var rango_variacion: float = 0.95
@export var velocidad_pulso: float = 3.2
@export var velocidad_parpadeo: float = 5.5

var desfase_temporal: float = 0.0

func _ready() -> void:
	# Desfase aleatorio para que cada luz parpadee a su propio ritmo:
	desfase_temporal = randf_range(0.0, 50.0)

func _process(_delta: float) -> void:
	var tiempo = (Time.get_ticks_msec() / 1000.0) + desfase_temporal
	
	# Parpadeo orgánico con picos y caídas marcadas:
	var onda_principal = sin(tiempo * velocidad_pulso)
	var golpe_parpadeo = sin(tiempo * velocidad_parpadeo + sin(tiempo * 2.0))
	
	# Usamos un factor que baja a valores cercanos a 0.2 y sube a 1.6 de forma clara
	var factor = (onda_principal * 0.6) + (golpe_parpadeo * 0.4)
	energy = max(0.15, energia_base + (factor * rango_variacion))

