extends CharacterBody2D
class_name QuisteEmboscada

const SFX_ECLOSION_QUISTE: AudioStream = preload("res://audio/Eclosion de huevo.wav")

var vida_actual: float = 150.0
var vida_max: float = 150.0
var esta_marcado_como_objetivo: bool = false
var activado: bool = false
var _cooldown_reapertura: float = 0.0
var heroes_ref: Array[CharacterBody2D] = []
var contenedor_entidades: Node2D = null
var escena_enemigo: PackedScene = null
var anim_sprite: AnimatedSprite2D = null
var barra_vida: ProgressBar = null
var circulo_objetivo_rojo: Node2D = null
var tween_pulso: Tween = null
var al_destruirse: Callable

func _ready() -> void:
	add_to_group("enemigos")
	collision_layer = 4
	collision_mask = 0
	input_pickable = true
	_inicializar_circulo_objetivo_rojo()

func configurar(p_heroes: Array[CharacterBody2D], p_contenedor: Node2D, p_enemigo: PackedScene, p_anim: AnimatedSprite2D, p_barra: ProgressBar, p_callback: Callable) -> void:
	heroes_ref = p_heroes
	contenedor_entidades = p_contenedor
	escena_enemigo = p_enemigo
	anim_sprite = p_anim
	barra_vida = p_barra
	al_destruirse = p_callback
	_iniciar_pulso()

func _iniciar_pulso() -> void:
	if tween_pulso != null:
		tween_pulso.kill()
	tween_pulso = create_tween().set_loops()
	tween_pulso.tween_property(anim_sprite, "scale", Vector2(0.35, 0.35), 0.7).set_trans(Tween.TRANS_SINE)
	tween_pulso.tween_property(anim_sprite, "scale", Vector2(0.31, 0.31), 0.7).set_trans(Tween.TRANS_SINE)

func _process(delta: float) -> void:
	var g_cr := get_node_or_null("/root/GestorGlobal")
	if g_cr != null and g_cr.get("crono_desatada_activa") == true:
		delta *= 0.22
	if _cooldown_reapertura > 0.0:
		_cooldown_reapertura -= delta
		return
	if activado:
		return
	for h in heroes_ref:
		if is_instance_valid(h) and global_position.distance_to(h.global_position) <= 280.0:
			_activar_emboscada()
			break

func _activar_emboscada() -> void:
	activado = true
	_cooldown_reapertura = 16.0
	if SFX_ECLOSION_QUISTE != null and is_inside_tree():
		var asp := AudioStreamPlayer.new()
		asp.stream = SFX_ECLOSION_QUISTE
		var gest := get_node_or_null("/root/GestorGlobal")
		var vol: float = float(gest.get("volumen_sfx")) if (gest != null and "volumen_sfx" in gest) else 1.0
		var en_crono_q: bool = gest != null and "crono_desatada_activa" in gest and bool(gest.get("crono_desatada_activa"))
		asp.pitch_scale = 0.58 if en_crono_q else 1.0
		asp.volume_db = -80.0 if vol <= 0.01 else linear_to_db(vol) - 2.0
		add_child(asp)
		asp.finished.connect(asp.queue_free)
		asp.play()
	if tween_pulso != null:
		tween_pulso.kill()
	if anim_sprite != null:
		anim_sprite.scale = Vector2(0.32, 0.32)
		anim_sprite.play("default")
	
	if escena_enemigo != null and contenedor_entidades != null:
		var _arbol_grp_78_1 := get_tree()
		var pilares: Array[Node] = []
		if _arbol_grp_78_1 != null:
			pilares = _arbol_grp_78_1.get_nodes_in_group("pilares_lava")
		for j in range(3):
			var origen := global_position + Vector2(0, -16)
			var destino := global_position + Vector2(randf_range(-95.0, 95.0), randf_range(-65.0, 85.0))
			for _intento in range(10):
				var cand: Vector2 = global_position + Vector2(randf_range(-115.0, 115.0), randf_range(-85.0, 105.0))
				var libre := true
				for p in pilares:
					if is_instance_valid(p) and p is Node2D and (p as Node2D).global_position.distance_to(cand) < 150.0:
						libre = false
						break
				if libre:
					destino = cand
					break
			var enemigo: Node2D = escena_enemigo.instantiate()
			enemigo.position = origen
			enemigo.scale = Vector2(0.25, 0.25)
			contenedor_entidades.add_child(enemigo)
			
			# Parábola de salida desde el centro del quiste
			var tw_salto := enemigo.create_tween()
			var pico := origen.lerp(destino, 0.5) + Vector2(0, -75.0)
			tw_salto.tween_property(enemigo, "position", pico, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw_salto.parallel().tween_property(enemigo, "scale", Vector2(0.65, 0.65), 0.25)
			tw_salto.tween_property(enemigo, "position", destino, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw_salto.parallel().tween_property(enemigo, "scale", Vector2(1.0, 1.0), 0.25)
	
	# Cerrar el quiste después de escupir enemigos y volver a palpitar
	var tw_cierre := create_tween()
	tw_cierre.tween_interval(1.3)
	tw_cierre.tween_callback(func():
		if is_instance_valid(anim_sprite):
			anim_sprite.play_backwards("default")
	)
	tw_cierre.tween_interval(1.1)
	tw_cierre.tween_callback(func():
		activado = false
		if is_instance_valid(anim_sprite):
			_iniciar_pulso()
	)

func recibir_dano(cantidad: float, _origen: Node2D = null, _es_critico: bool = false) -> void:
	vida_actual -= cantidad
	if barra_vida != null:
		barra_vida.value = maxf(0.0, vida_actual)
	if not activado and _cooldown_reapertura <= 0.0:
		_activar_emboscada()
	if vida_actual <= 0.0:
		var gestor := get_node_or_null("/root/GestorGlobal")
		if gestor != null and "objetivo_enemigo_marcado" in gestor and gestor.objetivo_enemigo_marcado == self:
			gestor.limpiar_objetivo_marcado()
		if al_destruirse.is_valid():
			al_destruirse.call()
		queue_free()


func obtener_distancia_a_punto(pos_origen: Vector2) -> float:
	return maxf(0.0, pos_origen.distance_to(global_position) - 36.0)


func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	var es_clic: bool = (event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and event.is_pressed())
	var es_toque: bool = (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
	if not (es_clic or es_toque):
		return
	var nivel_actual := get_tree().current_scene
	if nivel_actual != null:
		if "heroe_seleccionado" in nivel_actual and nivel_actual.heroe_seleccionado != null:
			return
		if "heroes_seleccionados" in nivel_actual and not nivel_actual.heroes_seleccionados.is_empty():
			return
		if nivel_actual.has_meta("bloqueo_marcado_frame") and int(nivel_actual.get_meta("bloqueo_marcado_frame")) == Engine.get_process_frames():
			return
	var gestor := get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("fijar_objetivo_marcado"):
		if gestor.objetivo_enemigo_marcado == self:
			gestor.limpiar_objetivo_marcado()
		else:
			gestor.fijar_objetivo_marcado(self)
	get_viewport().set_input_as_handled()


func establecer_marcado_como_objetivo(marcado: bool) -> void:
	esta_marcado_como_objetivo = marcado
	if circulo_objetivo_rojo != null:
		circulo_objetivo_rojo.visible = marcado


func _inicializar_circulo_objetivo_rojo() -> void:
	if circulo_objetivo_rojo == null:
		var script_flecha = load("res://scripts/Efectos/FlechaObjetivoRojo.gd")
		if script_flecha != null:
			circulo_objetivo_rojo = script_flecha.new()
		else:
			circulo_objetivo_rojo = Node2D.new()
		circulo_objetivo_rojo.name = "FlechaObjetivoRojo"
		add_child(circulo_objetivo_rojo)
	if circulo_objetivo_rojo.has_method("configurar_altura"):
		circulo_objetivo_rojo.configurar_altura(-72.0)
	circulo_objetivo_rojo.visible = esta_marcado_como_objetivo
	circulo_objetivo_rojo.z_index = 25
