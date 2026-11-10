# ==============================================================================
# EFECTO VISUAL DE IMPACTO (BURST DE PARTÍCULAS PIXEL ART): EfectoImpacto.gd
# ==============================================================================
# Este script crea una explosión de partículas tipo chispas/gotas celulares al conectar
# un impacto contra un enemigo.
# ==============================================================================
extends CPUParticles2D

func _ready() -> void:
	emitting = true
	# Autodestrucción tras terminar de emitir y desvanecerse
	var duracion_total: float = lifetime + 0.1
	var timer = get_tree().create_timer(duracion_total)
	timer.timeout.connect(queue_free)


## Método estático para instanciar y configurar el impacto en cualquier posición
static func crear_impacto(padre: Node, pos_global: Vector2, color_particulas: Color, cantidad_p: int = 14) -> CPUParticles2D:
	if padre == null:
		return null

	var efecto: CPUParticles2D = CPUParticles2D.new()
	efecto.name = "EfectoImpacto"
	efecto.set_script(load("res://scripts/Efectos/EfectoImpacto.gd"))
	efecto.global_position = pos_global
	efecto.z_index = 5
	efecto.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	# Textura pixel art nítida (3x3 en cruz)
	var ruta_tex: String = "res://sprites/Efectos/particula_impacto_pixel.png"
	if ResourceLoader.exists(ruta_tex):
		efecto.texture = load(ruta_tex)

	efecto.emitting = false
	efecto.one_shot = true
	efecto.explosiveness = 0.92
	efecto.amount = cantidad_p
	efecto.lifetime = 0.35
	efecto.direction = Vector2(0.0, -0.6)
	efecto.spread = 180.0
	efecto.gravity = Vector2(0.0, 95.0)
	efecto.initial_velocity_min = 45.0
	efecto.initial_velocity_max = 95.0
	efecto.scale_amount_min = 1.0
	efecto.scale_amount_max = 2.0
	efecto.color = color_particulas

	padre.add_child(efecto)
	efecto.emitting = true
	return efecto
