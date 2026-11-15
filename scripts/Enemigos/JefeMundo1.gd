# ==============================================================================
# SCRIPT DEL JEFE DEL MUNDO 1: JefeMundo1.gd
# ==============================================================================
# Controla el comportamiento y las estadísticas del Primer Jefe del Mundo 1.
# Hereda de Enemigo.gd, cumpliendo las reglas didácticas y de arquitectura en español:
# - Gran tamaño y presencia imponente en pantalla.
# - Gran reserva de vida y alto poder de ataque.
# - Fase de furia al descender al 50% de su vida máxima.
# ==============================================================================
extends "res://scripts/Enemigo.gd"

# --- CONFIGURACIONES DEL JEFE ---
@export_group("Configuración de Jefe")
## Título visual o nombre descriptivo del jefe patógeno.
@export var titulo_jefe: String = "Megacariocito Aberrante"

## Bandera de control para activar la fase de furia una sola vez.
var en_furia: bool = false

# --- REFERENCIAS A NODOS HIJOS ---
@onready var reproductor_animacion: AnimationPlayer = $AnimationPlayer
@onready var sprite_jefe: Sprite2D = $SpriteEnemigo

func _ready() -> void:
	# Asignamos estadísticas base de jefe de mundo:
	nombre_enemigo = titulo_jefe
	vida_maxima = 850.0
	vida_actual = vida_maxima
	poder_ataque = 28.0
	velocidad_movimiento = 55.0
	experiencia_al_morir = 150
	alcance_ataque = 55.0
	
	# Invocamos la inicialización del script padre (Enemigo.gd):
	super._ready()
	
	# Aseguramos que la animación de pulso / ondulación de tentáculos se reproduzca:
	if reproductor_animacion != null and reproductor_animacion.has_animation("caminar"):
		reproductor_animacion.play("caminar")

func recibir_dano(cantidad: float, atacante_heroe = null) -> void:
	super.recibir_dano(cantidad, atacante_heroe)
	
	# Activación de fase 2 / furia si la vida desciende por debajo de la mitad (50%):
	if not en_furia and vida_actual <= (vida_maxima * 0.5):
		en_furia = true
		_activar_fase_furia()

func _activar_fase_furia() -> void:
	# En fase de furia el jefe acelera su paso y adquiere un tinte rojizo amenazante:
	velocidad_movimiento = 85.0
	poder_ataque = 36.0
	if sprite_jefe != null:
		var tween_furia: Tween = create_tween()
		tween_furia.tween_property(sprite_jefe, "modulate", Color(1.3, 0.6, 0.6, 1.0), 0.5)
