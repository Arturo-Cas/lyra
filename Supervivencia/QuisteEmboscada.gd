extends StaticBody2D
class_name QuisteEmboscada

var vida_actual: float = 150.0
var vida_max: float = 150.0
var activado: bool = false
var heroes_ref: Array[CharacterBody2D] = []
var contenedor_entidades: Node2D = null
var escena_enemigo: PackedScene = null
var anim_sprite: AnimatedSprite2D = null
var barra_vida: ProgressBar = null
var tween_pulso: Tween = null
var al_destruirse: Callable

func _ready() -> void:
	add_to_group("enemigos")

func configurar(p_heroes: Array[CharacterBody2D], p_contenedor: Node2D, p_enemigo: PackedScene, p_anim: AnimatedSprite2D, p_barra: ProgressBar, p_callback: Callable) -> void:
	heroes_ref = p_heroes
	contenedor_entidades = p_contenedor
	escena_enemigo = p_enemigo
	anim_sprite = p_anim
	barra_vida = p_barra
	al_destruirse = p_callback
	
	tween_pulso = create_tween().set_loops()
	tween_pulso.tween_property(anim_sprite, "scale", Vector2(0.35, 0.35), 0.7).set_trans(Tween.TRANS_SINE)
	tween_pulso.tween_property(anim_sprite, "scale", Vector2(0.31, 0.31), 0.7).set_trans(Tween.TRANS_SINE)

func _process(_delta: float) -> void:
	if activado:
		return
	for h in heroes_ref:
		if is_instance_valid(h) and global_position.distance_to(h.global_position) <= 280.0:
			_activar_emboscada()
			break

func _activar_emboscada() -> void:
	activado = true
	if tween_pulso != null:
		tween_pulso.kill()
	if anim_sprite != null:
		anim_sprite.scale = Vector2(0.32, 0.32)
		anim_sprite.play("default")
	if escena_enemigo != null and contenedor_entidades != null:
		for j in range(3):
			var offset := Vector2(randf_range(-70.0, 70.0), randf_range(-70.0, 70.0))
			var enemigo: Node2D = escena_enemigo.instantiate()
			enemigo.position = global_position + offset
			contenedor_entidades.add_child(enemigo)

func recibir_dano(cantidad: float, _origen: Node2D = null, _es_critico: bool = false) -> void:
	vida_actual -= cantidad
	if barra_vida != null:
		barra_vida.value = maxf(0.0, vida_actual)
	if not activado:
		_activar_emboscada()
	if vida_actual <= 0.0:
		if al_destruirse.is_valid():
			al_destruirse.call()
		queue_free()
