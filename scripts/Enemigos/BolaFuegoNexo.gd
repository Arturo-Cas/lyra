# ==============================================================================
# SCRIPT DEL PROYECTIL: BolaFuegoNexo.gd
# ==============================================================================
# Proyectil parabólico lanzado por Nexo Ígneo.
# - Se desplaza en arco parabólico hacia la posición objetivo del héroe.
# - Al impactar con un héroe, le aplica daño directo y un efecto de quemadura por tiempo (DoT).
# ==============================================================================
extends Area2D

@export var velocidad: float = 380.0
@export var dano_impacto: float = 18.0
@export var dano_quemadura_por_segundo: float = 6.0
@export var duracion_quemadura: float = 4.0
@export var altura_arco: float = 90.0
var llamas_rojas: bool = false

var pos_origen: Vector2 = Vector2.ZERO
var pos_destino: Vector2 = Vector2.ZERO
var tiempo_total: float = 1.0
var tiempo_actual: float = 0.0
var entidad_dueno: Node = null
var trayectoria_indefinida: bool = false
var direccion: Vector2 = Vector2.RIGHT
var _limites_mapa: Rect2 = Rect2(0.0, 0.0, 5760.0, 3240.0)

@onready var sprite: Sprite2D = $Sprite2D
@onready var particulas: CPUParticles2D = get_node_or_null("CPUParticles2D")

func lanzar(origen: Vector2, destino: Vector2, dano_in: float, dueno: Node = null) -> void:
	pos_origen = origen
	pos_destino = destino
	global_position = origen
	dano_impacto = dano_in
	entidad_dueno = dueno
	
	var dist: float = origen.distance_to(destino)
	tiempo_total = maxf(0.5, dist / velocidad)
	tiempo_actual = 0.0
	direccion = (destino - origen).normalized()
	if direccion == Vector2.ZERO:
		direccion = Vector2.RIGHT
	_detectar_modo_supervivencia()

func _detectar_modo_supervivencia() -> void:
	var nodo: Node = get_parent()
	while nodo != null:
		if "MAPA_ANCHO" in nodo and "MAPA_ALTO" in nodo:
			trayectoria_indefinida = true
			_limites_mapa = Rect2(0.0, 0.0, float(nodo.get("MAPA_ANCHO")), float(nodo.get("MAPA_ALTO")))
			return
		nodo = nodo.get_parent()

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # Detecta héroes (capa 2)
	body_entered.connect(_on_body_entered)
	if llamas_rojas:
		_configurar_apariencia_llama_roja()

func _configurar_apariencia_llama_roja() -> void:
	if sprite != null:
		var halo := Sprite2D.new()
		halo.name = "HaloLlamaElite"
		halo.texture = sprite.texture
		halo.scale = Vector2(1.4, 1.4)
		halo.modulate = Color(1.0, 0.08, 0.2, 0.7)
		halo.z_index = -1
		var material := CanvasItemMaterial.new()
		material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		halo.material = material
		add_child(halo)
		sprite.modulate = Color(1.0, 0.65, 0.85, 1.0)

	if particulas != null:
		var gradiente := Gradient.new()
		gradiente.colors = PackedColorArray([
			Color(1.0, 0.72, 0.82, 0.98),
			Color(1.0, 0.08, 0.2, 0.88),
			Color(0.45, 0.0, 0.08, 0.0)
		])
		particulas.color_ramp = gradiente
		particulas.amount = 22
		particulas.lifetime = 0.45

func _physics_process(delta: float) -> void:
	if GestorGlobal != null and "crono_desatada_activa" in GestorGlobal and bool(GestorGlobal.get("crono_desatada_activa")):
		delta *= 0.22
	if trayectoria_indefinida:
		global_position += direccion * velocidad * delta
		if sprite != null:
			sprite.rotation += delta * 12.0
		if not _limites_mapa.has_point(global_position):
			queue_free()
		return

	tiempo_actual += delta
	var t: float = clampf(tiempo_actual / tiempo_total, 0.0, 1.0)
	
	# Interpolación lineal horizontal y parabólica vertical
	var pos_base: Vector2 = pos_origen.lerp(pos_destino, t)
	var elevacion: float = 4.0 * altura_arco * t * (1.0 - t)
	global_position = Vector2(pos_base.x, pos_base.y - elevacion)
	
	if sprite != null:
		sprite.rotation += delta * 12.0
	
	if t >= 1.0:
		_impactar_suelo()

func _on_body_entered(body: Node2D) -> void:
	if entidad_dueno != null and is_instance_valid(entidad_dueno) and body == entidad_dueno:
		return
	if body.is_in_group("enemigos"):
		return
	
	if body.is_in_group("heroes") or body.name in ["Lyra", "Phagos", "Aura"] or body.has_method("recibir_dano"):
		var dueno_valido = entidad_dueno if (entidad_dueno != null and is_instance_valid(entidad_dueno)) else null
		if body.has_method("recibir_dano"):
			body.recibir_dano(dano_impacto, dueno_valido)
		
		# Aplicar quemadura progresiva (DoT) al héroe
		_aplicar_quemadura_heroe(body)
		_efecto_explosion()
		queue_free()

func _impactar_suelo() -> void:
	_efecto_explosion()
	queue_free()

func _aplicar_quemadura_heroe(heroe: Node2D) -> void:
	# Si el héroe ya tiene un componente de quemadura de Nexo Ígneo, renovarlo; de lo contrario crearlo
	var quemadura_existente = heroe.get_node_or_null("EfectoQuemaduraNexo")
	if quemadura_existente != null:
		quemadura_existente.set_meta("tiempo_restante", maxf(float(quemadura_existente.get_meta("tiempo_restante", 0.0)), duracion_quemadura))
		quemadura_existente.set_meta("dano_seg", maxf(float(quemadura_existente.get_meta("dano_seg", 0.0)), dano_quemadura_por_segundo))
		if llamas_rojas:
			quemadura_existente.set_meta("llamas_rojas", true)
			if quemadura_existente.has_method("activar_llamas_rojas"):
				quemadura_existente.call("activar_llamas_rojas")
		return
	
	var quemador = Node.new()
	quemador.name = "EfectoQuemaduraNexo"
	quemador.set_meta("tiempo_restante", duracion_quemadura)
	quemador.set_meta("dano_seg", dano_quemadura_por_segundo)
	quemador.set_meta("llamas_rojas", llamas_rojas)
	quemador.set_script(preload("res://scripts/Enemigos/EfectoQuemadura.gd"))
	heroe.add_child(quemador)

func _efecto_explosion() -> void:
	var flash = Polygon2D.new()
	flash.polygon = PackedVector2Array([Vector2(-12, -12), Vector2(12, -12), Vector2(12, 12), Vector2(-12, 12)])
	flash.color = Color(1.8, 0.12, 0.18, 0.95) if llamas_rojas else Color(1.8, 0.4, 0.1, 0.95)
	flash.global_position = global_position
	if get_parent() != null:
		get_parent().add_child(flash)
		var tw = flash.create_tween()
		tw.tween_property(flash, "scale", Vector2(2.2, 2.2), 0.18)
		tw.parallel().tween_property(flash, "modulate:a", 0.0, 0.18)
		tw.tween_callback(flash.queue_free)
