# ==============================================================================
# SCRIPT DEL ALIADO: ArqueroMercurio.gd
# ==============================================================================
# Aliado sintético de mercurio líquido apostado sobre el Muro defensivo.
# - Aspecto plateado y reluciente, sin boca, silueta humanoide pequeña.
# - Permanece en su puesto sobre el muro vigilando el campo de batalla.
# - Detecta enemigos vivos en el lecho arterial, tensa su arco de mercurio
#   y dispara proyectiles de flecha líquida periódicamente.
# ==============================================================================
extends Node2D

@export var intervalo_disparo: float = 2.4
@export var rango_ataque: float = 650.0
@export var dano_flecha: float = 14.0
@export var escena_flecha: PackedScene = preload("res://escenas/Aliados/ProyectilFlechaMercurio.tscn")

var temporizador_disparo: float = 1.0
var objetivo_enemigo: Node2D = null

@onready var sprite: Sprite2D = $Sprite2D
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var luz_mercurio: PointLight2D = get_node_or_null("LuzMercurio")

func _ready() -> void:
	# Desfase aleatorio para que los 4 arqueros no disparen exactamente al mismo milisegundo
	temporizador_disparo = randf_range(0.8, 2.5)

	# Brillo metálico oscilante suave (pulso de mercurio líquido)
	_iniciar_pulso_liquido()

func _iniciar_pulso_liquido() -> void:
	var tween = create_tween().set_loops()
	tween.tween_property(sprite, "modulate", Color(1.18, 1.25, 1.35, 1.0), 1.2)
	tween.tween_property(sprite, "modulate", Color(0.95, 1.0, 1.08, 0.95), 1.2)

	if luz_mercurio != null:
		var tween_luz = create_tween().set_loops()
		tween_luz.tween_property(luz_mercurio, "energy", 1.05, 1.2)
		tween_luz.tween_property(luz_mercurio, "energy", 0.65, 1.2)

func _physics_process(delta: float) -> void:
	temporizador_disparo -= delta

	# Buscar objetivo enemigo si no tiene o el actual murió
	if objetivo_enemigo == null or not is_instance_valid(objetivo_enemigo) or objetivo_enemigo.is_queued_for_deletion():
		objetivo_enemigo = _buscar_enemigo_cercano()
	elif "vida_actual" in objetivo_enemigo and objetivo_enemigo.vida_actual <= 0.0:
		objetivo_enemigo = _buscar_enemigo_cercano()

	# Orientar el sprite hacia el objetivo
	if objetivo_enemigo != null and is_instance_valid(objetivo_enemigo):
		var dx = objetivo_enemigo.global_position.x - global_position.x
		if dx < -10.0:
			sprite.flip_h = true
		elif dx > 10.0:
			sprite.flip_h = false

	if temporizador_disparo <= 0.0:
		temporizador_disparo = intervalo_disparo + randf_range(-0.3, 0.3)
		if objetivo_enemigo != null and is_instance_valid(objetivo_enemigo):
			_disparar_flecha(objetivo_enemigo)

func _buscar_enemigo_cercano() -> Node2D:
	var _arbol_grp_64_1 := get_tree()
	var enemigos: Array[Node] = []
	if _arbol_grp_64_1 != null:
		enemigos = _arbol_grp_64_1.get_nodes_in_group("enemigos")
	var menor_dist: float = rango_ataque
	var mejor_enemigo: Node2D = null

	for e in enemigos:
		if e != null and is_instance_valid(e) and not e.is_queued_for_deletion():
			if "vida_actual" in e and e.vida_actual <= 0.0:
				continue
			var d = global_position.distance_to(e.global_position)
			if d < menor_dist:
				menor_dist = d
				mejor_enemigo = e

	return mejor_enemigo

func _disparar_flecha(enemigo: Node2D) -> void:
	if escena_flecha == null or enemigo == null:
		return

	# Animación de tensar y soltar
	if anim_player != null and anim_player.has_animation("disparo"):
		anim_player.play("disparo")
	else:
		_instanciar_proyectil(enemigo)

func _on_anim_shoot_point() -> void:
	if objetivo_enemigo != null and is_instance_valid(objetivo_enemigo):
		_instanciar_proyectil(objetivo_enemigo)

func _instanciar_proyectil(enemigo: Node2D) -> void:
	if not is_instance_valid(enemigo):
		return

	var flecha = escena_flecha.instantiate()
	if flecha == null:
		return

	var offset_origen = Vector2(8.0 if not sprite.flip_h else -8.0, 2.0)
	var pos_salida = global_position + offset_origen
	var pos_destino = enemigo.global_position

	flecha.inicializar(pos_salida, pos_destino, dano_flecha)

	# Añadir al nivel
	var arbol: SceneTree = get_tree()
	var raiz = arbol.current_scene if arbol != null else null
	if raiz != null:
		var contenedor = raiz.find_child("ContenedorProyectiles", true, false)
		if contenedor != null:
			contenedor.add_child(flecha)
		else:
			raiz.add_child(flecha)
	else:
		get_parent().add_child(flecha)
