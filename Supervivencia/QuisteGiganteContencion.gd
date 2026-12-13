extends CharacterBody2D
class_name QuisteGiganteContencion

const SFX_ECLOSION_QUISTE: AudioStream = preload("res://audio/Eclosion de huevo.wav")

var vida_actual: float = 2800.0
var vida_maxima: float = 2800.0
var esta_marcado_como_objetivo: bool = false

var _timer_spawn: float = 3.0
var _terminado: bool = false
var _en_espera: bool = false
var _contenedor_entidades: Node2D = null
var _escenas_enemigos: Array[PackedScene] = []
var _anim_sprite: AnimatedSprite2D = null
var _barra_vida: ProgressBar = null
var _circulo_objetivo: Node2D = null
var _tween_pulso: Tween = null
var _al_destruirse: Callable
var _al_generar_enemigo: Callable
var _centro_arena: Vector2 = Vector2.ZERO
var _radio_arena: float = 420.0
var _cantidad_enemigos_por_lote: int = 3
var _intervalo_generacion: float = 7.5
var _probabilidad_elite: float = 0.0
var _cantidad_elites_derrota: int = 5
var _aplicar_modificador_elite: Callable = Callable()


func _ready() -> void:
	add_to_group("enemigos")
	collision_layer = 4
	collision_mask = 0
	input_pickable = true
	_inicializar_circulo_objetivo()


func obtener_distancia_a_punto(pos_origen: Vector2) -> float:
	return maxf(0.0, pos_origen.distance_to(global_position) - 74.0)


func configurar(
	p_vida: float,
	p_contenedor: Node2D,
	p_escenas: Array[PackedScene],
	p_anim: AnimatedSprite2D,
	p_barra: ProgressBar,
	p_centro: Vector2,
	p_radio: float,
	p_al_destruirse: Callable,
	p_al_generar_enemigo: Callable
) -> void:
	vida_maxima = p_vida
	vida_actual = p_vida
	_contenedor_entidades = p_contenedor
	_escenas_enemigos = p_escenas
	_anim_sprite = p_anim
	_barra_vida = p_barra
	_centro_arena = p_centro
	_radio_arena = p_radio
	_al_destruirse = p_al_destruirse
	_al_generar_enemigo = p_al_generar_enemigo
	if _barra_vida != null:
		_barra_vida.max_value = vida_maxima
		_barra_vida.value = vida_actual
	_iniciar_pulso()


func configurar_progresion(
	p_cantidad_enemigos_por_lote: int,
	p_intervalo_generacion: float,
	p_probabilidad_elite: float,
	p_cantidad_elites_derrota: int,
	p_aplicar_modificador_elite: Callable
) -> void:
	# Guarda los parámetros de esta aparición; los valores iniciales mantienen intacta la primera oleada.
	_cantidad_enemigos_por_lote = maxi(1, p_cantidad_enemigos_por_lote)
	_intervalo_generacion = maxf(0.1, p_intervalo_generacion)
	_probabilidad_elite = clampf(p_probabilidad_elite, 0.0, 1.0)
	_cantidad_elites_derrota = maxi(1, p_cantidad_elites_derrota)
	_aplicar_modificador_elite = p_aplicar_modificador_elite


func _iniciar_pulso() -> void:
	if _anim_sprite == null:
		return
	if _tween_pulso != null:
		_tween_pulso.kill()
	_tween_pulso = create_tween().set_loops()
	_tween_pulso.tween_property(_anim_sprite, "scale", Vector2(0.92, 0.92), 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween_pulso.tween_property(_anim_sprite, "scale", Vector2(0.81, 0.81), 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func establecer_modo_espera(en_espera: bool) -> void:
	_en_espera = en_espera
	if en_espera:
		if is_in_group("enemigos"):
			remove_from_group("enemigos")
		collision_layer = 0
		input_pickable = false
		modulate.a = 0.55
		if _barra_vida != null:
			_barra_vida.visible = false
	else:
		if not is_in_group("enemigos"):
			add_to_group("enemigos")
		collision_layer = 4
		input_pickable = true
		modulate.a = 1.0
		if _barra_vida != null:
			_barra_vida.visible = true


func _process(delta: float) -> void:
	if _terminado or _en_espera:
		return
	var g_cr := get_node_or_null("/root/GestorGlobal")
	if g_cr != null and g_cr.get("crono_desatada_activa") == true:
		delta *= 0.22
	_timer_spawn -= delta
	if _timer_spawn <= 0.0:
		_timer_spawn = _intervalo_generacion
		_escupir_lote_enemigos(_cantidad_enemigos_por_lote, false, _aplicar_modificador_elite)


func _escupir_lote_enemigos(cantidad: int, como_elite: bool, aplicar_elite_cb: Callable) -> void:
	if _escenas_enemigos.is_empty() or _contenedor_entidades == null:
		return
	_reproducir_sonido_eclosion()
	if is_instance_valid(_anim_sprite):
		_anim_sprite.play("default")

	for _i in range(cantidad):
		var escena: PackedScene = _escenas_enemigos[randi() % _escenas_enemigos.size()]
		if escena == null:
			continue
		var origen: Vector2 = global_position + Vector2(0.0, -32.0)
		var ang: float = randf() * TAU
		var dist: float = randf_range(105.0, minf(240.0, _radio_arena - 95.0))
		var destino: Vector2 = _centro_arena + Vector2(cos(ang), sin(ang)) * dist
		var enemigo: Node2D = escena.instantiate()
		enemigo.position = origen
		enemigo.set_meta("elite_probabilidad_evaluada_sup", true)
		var escala_final: Vector2 = enemigo.scale
		enemigo.scale = escala_final * 0.25
		_contenedor_entidades.add_child(enemigo)

		# La oleada de fracaso siempre es élite; los lotes normales usan la probabilidad configurada para esta llegada.
		var es_elite: bool = como_elite or randf() < _probabilidad_elite
		var callback_elite: Callable = aplicar_elite_cb if aplicar_elite_cb.is_valid() else _aplicar_modificador_elite
		if es_elite and callback_elite.is_valid():
			callback_elite.call(enemigo)
			escala_final = enemigo.scale
			enemigo.scale = escala_final * 0.25

		if _al_generar_enemigo.is_valid():
			_al_generar_enemigo.call(enemigo)

		var tw_salto := enemigo.create_tween()
		var pico := origen.lerp(destino, 0.5) + Vector2(0.0, -90.0)
		tw_salto.tween_property(enemigo, "position", pico, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw_salto.parallel().tween_property(enemigo, "scale", escala_final * 0.65, 0.26)
		tw_salto.tween_property(enemigo, "position", destino, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw_salto.parallel().tween_property(enemigo, "scale", escala_final, 0.26)

	if not _terminado:
		var tw_cierre := create_tween()
		tw_cierre.tween_interval(1.2)
		tw_cierre.tween_callback(func():
			if is_instance_valid(_anim_sprite) and not _terminado:
				_anim_sprite.play_backwards("default")
		)
		tw_cierre.tween_interval(1.0)
		tw_cierre.tween_callback(func():
			if not _terminado:
				_iniciar_pulso()
		)


func _reproducir_sonido_eclosion() -> void:
	if SFX_ECLOSION_QUISTE == null or not is_inside_tree():
		return
	var asp := AudioStreamPlayer.new()
	asp.stream = SFX_ECLOSION_QUISTE
	var gest := get_node_or_null("/root/GestorGlobal")
	var vol: float = float(gest.get("volumen_sfx")) if (gest != null and "volumen_sfx" in gest) else 1.0
	var en_crono: bool = gest != null and "crono_desatada_activa" in gest and bool(gest.get("crono_desatada_activa"))
	asp.pitch_scale = 0.52 if en_crono else 0.85
	asp.volume_db = -80.0 if vol <= 0.01 else linear_to_db(vol) - 1.0
	add_child(asp)
	asp.finished.connect(asp.queue_free)
	asp.play()


func recibir_dano(cantidad: float, _origen: Node2D = null, _es_critico: bool = false) -> void:
	if _terminado or _en_espera:
		return
	vida_actual = maxf(0.0, vida_actual - cantidad)
	if _barra_vida != null:
		_barra_vida.value = vida_actual
	if is_instance_valid(_anim_sprite):
		_anim_sprite.modulate = Color(1.6, 0.8, 0.8, 1.0)
		var tw := create_tween()
		tw.tween_property(_anim_sprite, "modulate", Color(1.0, 0.55, 0.72, 1.0), 0.14)
	if vida_actual <= 0.0:
		_terminado = true
		collision_layer = 0
		collision_mask = 0
		if is_in_group("enemigos"):
			remove_from_group("enemigos")
		var gestor := get_node_or_null("/root/GestorGlobal")
		if gestor != null and "objetivo_enemigo_marcado" in gestor and gestor.objetivo_enemigo_marcado == self:
			gestor.limpiar_objetivo_marcado()
		if _al_destruirse.is_valid():
			_al_destruirse.call()
		var tw_m := create_tween().set_parallel(true)
		tw_m.tween_property(self, "modulate:a", 0.0, 0.45)
		tw_m.tween_property(self, "scale", scale * 1.15, 0.45)
		tw_m.chain().tween_callback(queue_free)


func escupir_oleada_elite_y_desaparecer(aplicar_elite_cb: Callable) -> void:
	if _terminado:
		return
	_terminado = true
	_en_espera = false
	modulate.a = 1.0
	collision_layer = 0
	collision_mask = 0
	if is_in_group("enemigos"):
		remove_from_group("enemigos")
	var gestor := get_node_or_null("/root/GestorGlobal")
	if gestor != null and "objetivo_enemigo_marcado" in gestor and gestor.objetivo_enemigo_marcado == self:
		gestor.limpiar_objetivo_marcado()
	var callback_elite: Callable = aplicar_elite_cb if aplicar_elite_cb.is_valid() else _aplicar_modificador_elite
	_escupir_lote_enemigos(_cantidad_elites_derrota, true, callback_elite)
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_callback(func():
		if is_instance_valid(self):
			_escupir_lote_enemigos(_cantidad_elites_derrota, true, callback_elite)
	)
	tw.tween_interval(0.95)
	tw.tween_property(self, "modulate:a", 0.0, 0.45)
	tw.tween_callback(queue_free)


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
	if _circulo_objetivo != null:
		_circulo_objetivo.visible = marcado


func _inicializar_circulo_objetivo() -> void:
	if _circulo_objetivo == null:
		var script_flecha = load("res://scripts/Efectos/FlechaObjetivoRojo.gd")
		if script_flecha != null:
			_circulo_objetivo = script_flecha.new()
		else:
			_circulo_objetivo = Node2D.new()
		_circulo_objetivo.name = "FlechaObjetivoRojo"
		add_child(_circulo_objetivo)
	if _circulo_objetivo.has_method("configurar_altura"):
		_circulo_objetivo.configurar_altura(-130.0)
	_circulo_objetivo.visible = esta_marcado_como_objetivo
	_circulo_objetivo.z_index = 25
