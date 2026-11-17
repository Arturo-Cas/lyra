# ==============================================================================
# SCRIPT DEL PROYECTIL FLECHA DE MERCURIO: ProyectilFlechaMercurio.gd
# ==============================================================================
# Flecha líquida disparada por los arqueros de mercurio apostados en el Muro.
# Trayectoria balística en parábola:
# - Se eleva formando un arco antes de descender hacia el objetivo en el suelo arterial.
# - Rota según la tangente de la parábola apuntando en la dirección del vuelo.
# - Si impacta a un enemigo en vuelo: inflige daño y produce salpicadura de mercurio.
# - Si no impacta a ningún enemigo: se clava en el suelo, permanece un instante
#   y luego se desvanece suavemente.
# ==============================================================================
extends Area2D

@export var velocidad_vuelo: float = 380.0
@export var dano_impacto: float = 14.0

var punto_origen: Vector2 = Vector2.ZERO
var punto_destino: Vector2 = Vector2.ZERO
var duracion_total: float = 1.0
var tiempo_vuelo: float = 0.0
var altura_arco: float = 48.0

var clavada_en_suelo: bool = false
var ha_impactado: bool = false

@onready var sprite_flecha: Sprite2D = $SpriteFlecha

func _ready() -> void:
	collision_layer = 0
	collision_mask = 4 # Capa 3 de Enemigos
	body_entered.connect(_al_entrar_cuerpo)

func inicializar(origen: Vector2, destino_suelo: Vector2, dano: float = 14.0) -> void:
	punto_origen = origen
	punto_destino = destino_suelo
	dano_impacto = dano
	global_position = origen

	var distancia = origen.distance_to(destino_suelo)
	# Duración calculada en base a la distancia para mantener velocidad consistente
	duracion_total = clampf(distancia / velocidad_vuelo, 0.45, 1.4)
	# Altura del arco en parábola proporcional a la distancia recorrida
	altura_arco = clampf(distancia * 0.22, 28.0, 85.0)

	# Orientación inicial
	var dir_inicial = (destino_suelo - origen).normalized()
	rotation = dir_inicial.angle()

func _physics_process(delta: float) -> void:
	if clavada_en_suelo or ha_impactado:
		return

	tiempo_vuelo += delta
	var t = clampf(tiempo_vuelo / duracion_total, 0.0, 1.0)

	# Posición base linealmente interpolada entre origen y destino
	var pos_base = punto_origen.lerp(punto_destino, t)
	# Elevación parabólica 4 * h * t * (1 - t)
	var elevacion = 4.0 * altura_arco * t * (1.0 - t)
	var pos_actual = Vector2(pos_base.x, pos_base.y - elevacion)

	# Calcular dirección tangente para orientar la punta de la flecha con precisión
	var t_siguiente = minf(t + 0.02, 1.0)
	var pos_siguiente_base = punto_origen.lerp(punto_destino, t_siguiente)
	var elev_siguiente = 4.0 * altura_arco * t_siguiente * (1.0 - t_siguiente)
	var pos_siguiente = Vector2(pos_siguiente_base.x, pos_siguiente_base.y - elev_siguiente)
	var tangente = (pos_siguiente - pos_actual).normalized()

	global_position = pos_actual
	if tangente != Vector2.ZERO:
		rotation = tangente.angle()

	# Si completó la trayectoria en el suelo sin tocar a ningún enemigo: se clava
	if t >= 1.0:
		_clavar_en_suelo()

func _al_entrar_cuerpo(cuerpo: Node2D) -> void:
	if clavada_en_suelo or ha_impactado or cuerpo == null or cuerpo.is_queued_for_deletion():
		return

	if cuerpo.is_in_group("enemigos") or cuerpo.has_method("recibir_dano"):
		ha_impactado = true
		if cuerpo.has_method("recibir_dano"):
			cuerpo.recibir_dano(dano_impacto)
		_crear_salpicadura_mercurio(global_position)
		queue_free()

func _clavar_en_suelo() -> void:
	clavada_en_suelo = true
	# Desactivar colisiones para que no dañe después de aterrizar
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)

	# Efecto visual: se clava en el piso con leve inclinación, permanece ~0.9s y se desvanece
	if sprite_flecha != null:
		var tw = create_tween()
		# Breve temblor de impacto en el suelo
		tw.tween_property(sprite_flecha, "scale", Vector2(0.9, 0.9), 0.05)
		tw.tween_property(sprite_flecha, "scale", Vector2(1.0, 1.0), 0.05)
		# Esperar clavada en el suelo
		tw.tween_interval(0.9)
		# Desvanecerse suavemente
		tw.tween_property(sprite_flecha, "modulate:a", 0.0, 0.45)
		tw.tween_callback(queue_free)
	else:
		get_tree().create_timer(1.2).timeout.connect(queue_free)

func _crear_salpicadura_mercurio(pos: Vector2) -> void:
	var parent_nodo = get_parent()
	if parent_nodo == null:
		return

	var particula = Sprite2D.new()
	particula.texture = sprite_flecha.texture if sprite_flecha != null else null
	particula.global_position = pos
	particula.rotation = rotation
	particula.scale = Vector2(0.7, 0.7)
	particula.modulate = Color(1.2, 1.3, 1.5, 0.9)
	parent_nodo.add_child(particula)

	var tw = particula.create_tween()
	tw.tween_property(particula, "scale", Vector2(1.3, 0.1), 0.12)
	tw.parallel().tween_property(particula, "modulate:a", 0.0, 0.12)
	tw.tween_callback(particula.queue_free)
