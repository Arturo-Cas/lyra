class_name HeroeAuraSupervivencia
extends "res://scripts/Heroe.gd"

@onready var animated_sprite_2d: AnimatedSprite2D = $Visual/AnimatedSprite2D

## ==============================================================================
## Aura.gd (Heroína Soporte y Táctico - Sistema con AnimatedSprite2D)
## ==============================================================================
## Animaciones: idle, move, attack, curar
## Combate a distancia con báculo + rayo.
## Habilidad "Aura Regenerativa" + Escudo de Resonancia Vital.
## ==============================================================================

# --- PARÁMETROS CONFIGURABLES DE SOPORTE ---
@export_group("Habilidad de Curación")
@export var cantidad_curacion: float = 40.0
@export var duracion_area_curacion: float = 3.5

var cooldown_escudo_aliados_restante: float = 0.0
const COOLDOWN_ESCUDO_ALIADOS_AURA: float = 14.0

# --- REFERENCIAS A NODOS ---
@onready var visual: Node2D = get_node_or_null("Visual")
@onready var punto_baculo: Marker2D = get_node_or_null("Visual/PuntoBaculo")
@onready var rayo_visual: Line2D = get_node_or_null("RayoVisual")
@onready var rayo_nucleo: Line2D = get_node_or_null("RayoVisual/RayoNucleo")
@onready var sensor_enemigos: Area2D = get_node_or_null("SensorEnemigos")

# Efecto visual dinámico de curación
var area_curacion_visual: Node2D = null
var particulas_curacion: CPUParticles2D = null
var circulo_halo_curacion: Node2D = null
var _tween_curacion: Tween = null
var _temporizador_pulsos_curacion: float = 0.0
var _tiempo_curacion_restante: float = 0.0
const RADIO_CURACION: float = 95.0

# --- VARIABLES DE CONTROL INTERNO ---
var estado_actual_anim: String = ""
var atacando: bool = false
var ejecutando_cast_curar: bool = false
var _timer_cast_curar_seguridad: float = 0.0
var destino_movimiento_pendiente: Vector2 = Vector2.ZERO
var tiene_movimiento_pendiente: bool = false
var _rayo_activo: bool = false
var dano_aplicado_en_este_ataque: bool = false
var objetivo_ataque_actual: Node2D = null
var ultima_posicion_objetivo_ataque: Vector2 = Vector2.ZERO

var escala_base_sprite: Vector2 = Vector2.ONE
var escala_base_visual: Vector2 = Vector2.ONE

func _ready() -> void:
	id_heroe = "dendritica"
	nombre_heroe = "Aura"
	rol_heroe = "Soporte y Táctico"
	nombre_habilidad = "Aura Regenerativa"
	tiempo_recarga_habilidad = 12.0
	tiempo_entre_ataques = 1.35
	alcance_cuerpo_a_cuerpo = 35.0
	alcance_distancia = 180.0
	super._ready()

	if animated_sprite_2d != null:
		animated_sprite_2d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		escala_base_sprite = animated_sprite_2d.scale
		if not animated_sprite_2d.animation_finished.is_connected(_al_terminar_animacion):
			animated_sprite_2d.animation_finished.connect(_al_terminar_animacion)

	if visual != null:
		escala_base_visual = visual.scale

	if rayo_visual != null:
		rayo_visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rayo_visual.visible = false
	if rayo_nucleo != null:
		rayo_nucleo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_crear_efecto_visual_curacion()
	_cambiar_estado_sprite("idle")


func _physics_process(delta: float) -> void:
	if ejecutando_cast_curar:
		_timer_cast_curar_seguridad -= delta
		if _timer_cast_curar_seguridad <= 0.0 or (animated_sprite_2d != null and animated_sprite_2d.animation != "curar"):
			ejecutando_cast_curar = false
			if tiene_movimiento_pendiente:
				tiene_movimiento_pendiente = false
				super.ordenar_movimiento_a(destino_movimiento_pendiente)
		else:
			velocity = Vector2.ZERO
			esta_moviendose = false

	var esta_totalmente_inmovil: bool = (not esta_moviendose) or velocity.length_squared() < 4.0

	if _rayo_activo:
		if not is_instance_valid(objetivo_ataque_actual) or objetivo_ataque_actual.is_queued_for_deletion() or ("vida_actual" in objetivo_ataque_actual and objetivo_ataque_actual.vida_actual <= 0.0):
			_ocultar_rayo()
		else:
			_actualizar_geometria_rayo()

	if not esta_totalmente_inmovil and not ejecutando_cast_curar:
		if atacando:
			atacando = false
			_ocultar_rayo()
			objetivo_ataque_actual = null
			ultima_posicion_objetivo_ataque = Vector2.ZERO
			temporizador_ataque = minf(tiempo_entre_ataques, 0.35)
		listo_para_atacar = false
		_ocultar_rayo()
		if abs(velocity.x) > 0.01:
			orientar_personaje(velocity.x < 0.0)
		reproducir_caminata()
	else:
		if not atacando and not ejecutando_cast_curar:
			if enemigo_objetivo != null and is_instance_valid(enemigo_objetivo) and not enemigo_objetivo.is_queued_for_deletion():
				var dir_x: float = enemigo_objetivo.global_position.x - global_position.x
				if abs(dir_x) > 0.1:
					orientar_personaje(dir_x < 0.0)
			reproducir_idle()

	if _tiempo_curacion_restante > 0.0:
		_tiempo_curacion_restante -= delta
		_temporizador_pulsos_curacion -= delta
		if _temporizador_pulsos_curacion <= 0.0:
			_temporizador_pulsos_curacion = 0.5
			_aplicar_pulso_curativo_en_area()
		if _tiene_mejora("pasiva_1") or _tiene_mejora("mejora_activable"):
			_aplicar_ralentizacion_enemigos_en_area()
		if _tiempo_curacion_restante <= 0.0:
			_tiempo_curacion_restante = 0.0
			_limpiar_santuario_inmune()
			if GestorGlobal != null and GestorGlobal.has_method("detener_sfx_aura_curacion"):
				GestorGlobal.detener_sfx_aura_curacion(true)
			if not atacando and not ejecutando_cast_curar:
				if esta_moviendose or not velocity.is_zero_approx():
					reproducir_caminata()
				else:
					reproducir_idle()

	if cooldown_escudo_aliados_restante > 0.0:
		cooldown_escudo_aliados_restante -= delta
		if cooldown_escudo_aliados_restante < 0.0:
			cooldown_escudo_aliados_restante = 0.0

	super._physics_process(delta)


func procesar_estado_combate(delta: float) -> void:
	var esta_totalmente_inmovil: bool = (not esta_moviendose) or velocity.length_squared() < 4.0
	if not esta_totalmente_inmovil or ejecutando_cast_curar:
		listo_para_atacar = false
		return

	if temporizador_ataque > 0.0:
		temporizador_ataque -= delta
		if temporizador_ataque <= 0.0:
			temporizador_ataque = 0.0
			listo_para_atacar = true
	else:
		listo_para_atacar = true

	if listo_para_atacar and not atacando and enemigo_objetivo != null and is_instance_valid(enemigo_objetivo) and not enemigo_objetivo.is_queued_for_deletion():
		if has_method("puede_atacar_a_enemigo") and not call("puede_atacar_a_enemigo", enemigo_objetivo):
			enemigo_objetivo = null
			return
		var dist: float = enemigo_objetivo.obtener_distancia_a_punto(global_position) if enemigo_objetivo.has_method("obtener_distancia_a_punto") else global_position.distance_to(enemigo_objetivo.global_position)
		var rango_disp: float = alcance_distancia
		var en_isla: bool = false
		if has_method("esta_sobre_isla_flotante") and call("esta_sobre_isla_flotante") != "":
			en_isla = true
			rango_disp = maxf(rango_disp, 450.0)
		if dist <= rango_disp or (en_isla and "es_extremidad_jefe" in enemigo_objetivo and enemigo_objetivo.es_extremidad_jefe):
			ejecutar_ataque_a_objetivo(enemigo_objetivo)


func ejecutar_ataque_a_objetivo(objetivo: Node2D) -> bool:
	var esta_totalmente_inmovil: bool = (not esta_moviendose) or velocity.length_squared() < 4.0
	if not esta_totalmente_inmovil or not listo_para_atacar or atacando or ejecutando_cast_curar:
		return false
	if objetivo == null or not is_instance_valid(objetivo) or objetivo.is_queued_for_deletion():
		return false

	objetivo_ataque_actual = objetivo
	ultima_posicion_objetivo_ataque = objetivo.global_position + Vector2(0, -12)

	var dir_x: float = objetivo.global_position.x - global_position.x
	if abs(dir_x) > 0.1:
		orientar_personaje(dir_x < 0.0)

	atacando = true
	dano_aplicado_en_este_ataque = false
	_cambiar_estado_sprite("attack")

	var temporizador_disparo_rayo = get_tree().create_timer(0.26)
	temporizador_disparo_rayo.timeout.connect(func():
		if atacando and not ejecutando_cast_curar:
			_disparar_rayo()
			if not dano_aplicado_en_este_ataque and objetivo_ataque_actual != null and is_instance_valid(objetivo_ataque_actual) and not objetivo_ataque_actual.is_queued_for_deletion():
				if objetivo_ataque_actual.has_method("recibir_dano"):
					objetivo_ataque_actual.recibir_dano(poder_ataque, self)
					dano_aplicado_en_este_ataque = true
					aplicar_robo_de_vida(poder_ataque)
					ataque_ejecutado.emit(poder_ataque, global_position)
					if _tiene_mejora("pasiva_2") and randf() < 0.20:
						if objetivo_ataque_actual.has_method("aplicar_vulnerabilidad_enzimatica"):
							objetivo_ataque_actual.aplicar_vulnerabilidad_enzimatica(4.0)
							print("[Aura] ¡Pasiva 2 activada! Vulnerabilidad enzimática aplicada al blanco.")
							if GestorGlobal != null and GestorGlobal.has_method("esta_evolucion_habilidad_activa") and GestorGlobal.esta_evolucion_habilidad_activa("dendritica", "pasiva_2"):
								_propagar_vulnerabilidad_catalisis(objetivo_ataque_actual, 2, 180.0)
					if bono_rayo_plasma > 0.0:
						var tirada_plasma: float = randf() * 100.0
						if tirada_plasma <= bono_rayo_plasma:
							if objetivo_ataque_actual != null and is_instance_valid(objetivo_ataque_actual):
								_encadenar_rayo_plasma_desde(objetivo_ataque_actual)
	)

	temporizador_ataque = tiempo_entre_ataques
	listo_para_atacar = false
	return true


# ==============================================================================
# HABILIDAD ACTIVA: AURA REGENERATIVA
# ==============================================================================
func activar_habilidad() -> bool:
	if acciones_desactivadas or modo_marcha_victoria or vida_actual <= 0.0:
		return false
	if not habilidad_lista:
		return false
	habilidad_lista = false
	_ocultar_rayo()
	ejecutar_habilidad_aura()
	habilidad_activada.emit("Aura Regenerativa", duracion_area_curacion)
	return true


func activar_segunda_habilidad() -> bool:
	if acciones_desactivadas or modo_marcha_victoria or vida_actual <= 0.0:
		return false
	if not _tiene_mejora("segunda_activable"):
		print("[Aura] Segunda activable (Escudo de Resonancia Vital) no desbloqueada aún.")
		return false
	if cooldown_escudo_aliados_restante > 0.0:
		return false
	_ocultar_rayo()
	ejecutar_escudo_resonancia_aliados()
	segunda_habilidad_activada.emit("Escudo de Resonancia Vital", COOLDOWN_ESCUDO_ALIADOS_AURA)
	return true


func ejecutar_habilidad_aura() -> void:
	if atacando:
		atacando = false
		objetivo_ataque_actual = null
		ultima_posicion_objetivo_ataque = Vector2.ZERO
		temporizador_ataque = minf(tiempo_entre_ataques, 0.4)
	_ocultar_rayo()
	if esta_moviendose or not velocity.is_zero_approx():
		tiene_movimiento_pendiente = true
		destino_movimiento_pendiente = posicion_objetivo
		esta_moviendose = false
		velocity = Vector2.ZERO
	else:
		tiene_movimiento_pendiente = false
	ejecutando_cast_curar = true
	_timer_cast_curar_seguridad = 1.4
	tiempo_recarga_actual = tiempo_recarga_habilidad
	_cambiar_estado_sprite("curar")
	_tiempo_curacion_restante = duracion_area_curacion
	_temporizador_pulsos_curacion = 0.0
	_aplicar_pulso_curativo_en_area()
	_disparar_efecto_visual_curacion()
	if GestorGlobal != null and GestorGlobal.has_method("iniciar_sfx_aura_curacion"):
		GestorGlobal.iniciar_sfx_aura_curacion()


func ejecutar_escudo_resonancia_aliados() -> void:
	cooldown_escudo_aliados_restante = COOLDOWN_ESCUDO_ALIADOS_AURA
	aplicar_reloj_mitosis_hab2()
	print("[Aura] ¡SEGUNDA ACTIVABLE ACTIVADA! Escudo de Resonancia Vital desplegado a aliados y Aura.")
	if not atacando:
		_cambiar_estado_sprite("curar")
		get_tree().create_timer(0.5).timeout.connect(func():
			if not atacando:
				reproducir_idle()
		)
	var gestor = get_node_or_null("/root/GestorGlobal")
	var nv_res: int = _obtener_nivel_perk_sup_o_global("resonancia_pulso_curativo")
	var tiene_resonancia_cadena: bool = nv_res > 0
	if tiene_resonancia_cadena:
		if gestor != null and gestor.has_method("reproducir_sfx_aura_resonancia_cadena"):
			gestor.reproducir_sfx_aura_resonancia_cadena()
	else:
		if gestor != null and gestor.has_method("reproducir_sfx_aura_escudo"):
			gestor.reproducir_sfx_aura_escudo()
	var dur_vit: float = (7.5 if nv_res >= 2 else 5.0) * (1.0 + bono_escudo_duracion_cd_vel / 100.0)
	var vel_escudo: float = 0.35 if nv_res >= 2 else 0.20
	var cura_pct: float = 0.45 if nv_res >= 2 else 0.25
	var dur_inm: float = 10.0 if nv_res >= 2 else 6.0
	var _arbol_grp_302_1 := get_tree()
	var aliados: Array[Node] = []
	if _arbol_grp_302_1 != null:
		aliados = _arbol_grp_302_1.get_nodes_in_group("heroes")
	for aliado in aliados:
		if aliado is CharacterBody2D and is_instance_valid(aliado) and not aliado.is_queued_for_deletion():
			if aliado.has_method("aplicar_resonancia_vital"):
				aliado.aplicar_resonancia_vital(dur_vit, vel_escudo, tiene_resonancia_cadena)
			if tiene_resonancia_cadena:
				if aliado.has_method("curar_vida") and "vida_maxima" in aliado:
					aliado.curar_vida(aliado.vida_maxima * cura_pct)
				if aliado.has_method("otorgar_inmunidad_inmovilizacion"):
					aliado.otorgar_inmunidad_inmovilizacion(dur_inm)

func _obtener_escena_actual() -> Node:
	if not is_inside_tree():
		return null
	var arbol: SceneTree = get_tree()
	return arbol.current_scene if arbol != null else null

func _tiene_perk_sup_o_global(id_perk: String) -> bool:
	return _obtener_nivel_perk_sup_o_global(id_perk) > 0

func _obtener_nivel_perk_sup_o_global(id_perk: String) -> int:
	var sc = _obtener_escena_actual()
	if sc != null and sc.has_method("obtener_nivel_perk_supervivencia"):
		return int(sc.call("obtener_nivel_perk_supervivencia", id_perk))
	if sc != null and sc.has_method("tiene_perk_supervivencia") and bool(sc.call("tiene_perk_supervivencia", id_perk)):
		return 1
	var g = get_node_or_null("/root/GestorGlobal")
	if g != null and g.has_method("tiene_mejora_perk") and g.tiene_mejora_perk(id_perk):
		return 1
	return 0


func _obtener_radio_curacion_efectivo() -> float:
	var tiene_pasiva_ampliada: bool = _tiene_mejora("pasiva_1")
	return RADIO_CURACION * (2.5 if tiene_pasiva_ampliada else 1.0)


func _propagar_vulnerabilidad_catalisis(origen: Node2D, max_objetivos: int = 2, radio: float = 180.0) -> void:
	if not is_inside_tree() or origen == null or not is_instance_valid(origen):
		return
	var candidatos: Array[Dictionary] = []
	var _arbol_grp_343_2 := get_tree()
	var _nodos_grp_343_2: Array[Node] = []
	if _arbol_grp_343_2 != null:
		_nodos_grp_343_2 = _arbol_grp_343_2.get_nodes_in_group("enemigos")
	for e in _nodos_grp_343_2:
		if e != origen and e is Node2D and is_instance_valid(e) and not e.is_queued_for_deletion():
			var d: float = origen.global_position.distance_to((e as Node2D).global_position)
			if d <= radio:
				candidatos.append({"nodo": e, "dist": d})
	candidatos.sort_custom(func(a, b): return float(a["dist"]) < float(b["dist"]))
	var conteo: int = mini(max_objetivos, candidatos.size())
	for i in range(conteo):
		var obj: Node2D = candidatos[i]["nodo"]
		if is_instance_valid(obj) and obj.has_method("aplicar_vulnerabilidad_enzimatica"):
			obj.aplicar_vulnerabilidad_enzimatica(4.0)


func _aplicar_pulso_curativo_en_area() -> void:
	var curacion_por_pulso: float = cantidad_curacion / (duracion_area_curacion / 0.5)
	var radio_efectivo: float = _obtener_radio_curacion_efectivo()
	var _arbol_grp_359_3 := get_tree()
	var aliados: Array[Node] = []
	if _arbol_grp_359_3 != null:
		aliados = _arbol_grp_359_3.get_nodes_in_group("heroes")
	for aliado in aliados:
		if aliado is CharacterBody2D and is_instance_valid(aliado) and not aliado.is_queued_for_deletion():
			var dist: float = global_position.distance_to(aliado.global_position)
			if dist <= radio_efectivo:
				var exceso_curacion: float = 0.0
				if "vida_actual" in aliado and "vida_maxima" in aliado:
					if float(aliado.vida_actual) >= float(aliado.vida_maxima):
						exceso_curacion = curacion_por_pulso
					elif float(aliado.vida_actual) + curacion_por_pulso > float(aliado.vida_maxima):
						exceso_curacion = (float(aliado.vida_actual) + curacion_por_pulso) - float(aliado.vida_maxima)
				if aliado.has_method("curar_vida"):
					aliado.curar_vida(curacion_por_pulso)
				elif "vida_actual" in aliado and "vida_maxima" in aliado:
					aliado.vida_actual = minf(aliado.vida_maxima, aliado.vida_actual + curacion_por_pulso)
					if aliado.has_method("actualizar_interfaz_visual"):
						aliado.actualizar_interfaz_visual()
				# Evolución Pasiva 1: Santuario Vital (reducción de daño + escudo no acumulable por exceso)
				if GestorGlobal != null and GestorGlobal.has_method("esta_evolucion_habilidad_activa") and GestorGlobal.esta_evolucion_habilidad_activa("dendritica", "pasiva_1"):
					if aliado.has_method("aplicar_santuario_vital_aura"):
						aliado.aplicar_santuario_vital_aura(0.75)
					if exceso_curacion > 0.5 and aliado.has_method("aplicar_escudo_santuario_vital"):
						aliado.aplicar_escudo_santuario_vital(exceso_curacion)


func _aplicar_ralentizacion_enemigos_en_area() -> void:
	var radio_efectivo: float = _obtener_radio_curacion_efectivo()
	var _arbol_grp_386_4 := get_tree()
	var enemigos: Array[Node] = []
	if _arbol_grp_386_4 != null:
		enemigos = _arbol_grp_386_4.get_nodes_in_group("enemigos")
	for enemigo in enemigos:
		if enemigo is CharacterBody2D and is_instance_valid(enemigo) and not enemigo.is_queued_for_deletion():
			var dist: float = global_position.distance_to(enemigo.global_position)
			if dist <= radio_efectivo:
				if enemigo.has_method("aplicar_ralentizacion"):
					enemigo.aplicar_ralentizacion(0.55, 1.2)


func _crear_efecto_visual_curacion() -> void:
	area_curacion_visual = Node2D.new()
	area_curacion_visual.name = "AreaCuracionVisual"
	area_curacion_visual.position = Vector2(0, 1.0)
	area_curacion_visual.z_index = 0
	area_curacion_visual.show_behind_parent = true
	area_curacion_visual.visible = false
	add_child(area_curacion_visual)
	move_child(area_curacion_visual, 0)

	circulo_halo_curacion = Node2D.new()
	circulo_halo_curacion.name = "HaloCuracion"
	circulo_halo_curacion.scale = Vector2(1.0, 0.28)
	circulo_halo_curacion.draw.connect(_dibujar_halo_curacion)
	area_curacion_visual.add_child(circulo_halo_curacion)

	particulas_curacion = CPUParticles2D.new()
	particulas_curacion.name = "ParticulasCuracion"
	particulas_curacion.emitting = false
	particulas_curacion.one_shot = false
	particulas_curacion.amount = 70
	particulas_curacion.lifetime = 1.4
	particulas_curacion.explosiveness = 0.05
	particulas_curacion.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	particulas_curacion.z_index = 1
	particulas_curacion.scale = Vector2(1.0, 0.28)
	particulas_curacion.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	particulas_curacion.emission_sphere_radius = 84.0
	particulas_curacion.gravity = Vector2(0, -75)
	particulas_curacion.initial_velocity_min = 8.0
	particulas_curacion.initial_velocity_max = 24.0
	particulas_curacion.scale_amount_min = 2.0
	particulas_curacion.scale_amount_max = 3.5
	particulas_curacion.color = Color(0.35, 1.3, 0.55, 1.0)
	var grad = Gradient.new()
	grad.set_color(0, Color(0.9, 1.5, 0.9, 1.0))
	grad.add_point(0.2, Color(0.35, 1.3, 0.55, 0.95))
	grad.add_point(0.7, Color(0.15, 1.1, 0.4, 0.7))
	grad.set_color(1, Color(0.05, 0.8, 0.2, 0.0))
	particulas_curacion.color_ramp = grad
	area_curacion_visual.add_child(particulas_curacion)


func _dibujar_halo_curacion() -> void:
	if not circulo_halo_curacion:
		return
	circulo_halo_curacion.draw_circle(Vector2.ZERO, 92.0, Color(0.12, 0.85, 0.35, 0.28))
	circulo_halo_curacion.draw_arc(Vector2.ZERO, 92.0, 0, TAU, 48, Color(0.4, 1.45, 0.65, 0.95), 2.8)
	circulo_halo_curacion.draw_arc(Vector2.ZERO, 64.0, 0, TAU, 36, Color(0.65, 1.55, 0.8, 0.85), 2.0)
	circulo_halo_curacion.draw_arc(Vector2.ZERO, 36.0, 0, TAU, 28, Color(0.85, 1.65, 0.95, 0.75), 1.5)


func _disparar_efecto_visual_curacion(duracion_override: float = -1.0) -> void:
	if not area_curacion_visual:
		return
	if _tween_curacion and _tween_curacion.is_valid():
		_tween_curacion.kill()
	area_curacion_visual.visible = true
	area_curacion_visual.scale = Vector2(0.3, 0.3)
	area_curacion_visual.modulate = Color(1, 1, 1, 0.0)
	if particulas_curacion:
		particulas_curacion.emitting = true
	var dur_v: float = duracion_override if duracion_override > 0.0 else duracion_area_curacion
	_tween_curacion = create_tween()
	_tween_curacion.set_parallel(true)
	var tiene_pasiva_ampliada: bool = _tiene_mejora("pasiva_1")
	var escala_final: Vector2 = Vector2(2.5, 2.5) if tiene_pasiva_ampliada else Vector2(1.0, 1.0)
	_tween_curacion.tween_property(area_curacion_visual, "scale", escala_final, 0.35)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_curacion.tween_property(area_curacion_visual, "modulate:a", 1.0, 0.25)
	_tween_curacion.chain().tween_interval(dur_v)
	_tween_curacion.chain().tween_property(area_curacion_visual, "modulate:a", 0.0, 0.6)
	_tween_curacion.chain().tween_callback(func():
		if particulas_curacion:
			particulas_curacion.emitting = false
		if area_curacion_visual:
			area_curacion_visual.visible = false
	)


# ==============================================================================
# GEOMETRÍA Y EFECTO DEL RAYO DEL BÁCULO
# ==============================================================================
const PUNTAS_BACULO_ATAQUE: Array[Vector2] = [
	Vector2(6.0, -26.0),
	Vector2(8.0, -23.0),
	Vector2(13.0, -22.0),
	Vector2(13.0, -22.0),
	Vector2(14.0, -22.0),
	Vector2(-30.0, -31.0),
	Vector2(23.0, -24.0),
	Vector2(11.0, -26.0),
	Vector2(7.0, -26.0)
]

func _obtener_origen_rayo_local() -> Vector2:
	var flip_x: float = visual.scale.x if visual else 1.0
	if estado_actual_anim == "attack" and animated_sprite_2d:
		var frm: int = clampi(animated_sprite_2d.frame, 0, PUNTAS_BACULO_ATAQUE.size() - 1)
		var p_local = PUNTAS_BACULO_ATAQUE[frm]
		return Vector2(p_local.x * flip_x, p_local.y)
	if punto_baculo:
		return punto_baculo.position * Vector2(flip_x, 1.0)
	return Vector2(16.0 * flip_x, -26.0)


func _obtener_destino_rayo_local() -> Vector2:
	if objetivo_ataque_actual and is_instance_valid(objetivo_ataque_actual) and not objetivo_ataque_actual.is_queued_for_deletion():
		ultima_posicion_objetivo_ataque = objetivo_ataque_actual.global_position + Vector2(0, -12)
		return to_local(ultima_posicion_objetivo_ataque)
	if ultima_posicion_objetivo_ataque != Vector2.ZERO:
		return to_local(ultima_posicion_objetivo_ataque)
	var dir_x = visual.scale.x if visual else 1.0
	return _obtener_origen_rayo_local() + Vector2(dir_x * alcance_distancia, 0)


func _actualizar_geometria_rayo() -> void:
	if not rayo_visual or not _rayo_activo:
		return
	if not atacando or ejecutando_cast_curar:
		_ocultar_rayo()
		return
	var origen := _obtener_origen_rayo_local()
	var destino := _obtener_destino_rayo_local()
	rayo_visual.clear_points()
	rayo_visual.add_point(origen)
	var mid := (origen + destino) * 0.5
	var normal := (destino - origen).orthogonal().normalized()
	var jitter := normal * randf_range(-1.5, 1.5)
	rayo_visual.add_point(mid + jitter)
	rayo_visual.add_point(destino)
	if rayo_nucleo:
		rayo_nucleo.clear_points()
		rayo_nucleo.add_point(origen)
		rayo_nucleo.add_point(mid + jitter * 0.5)
		rayo_nucleo.add_point(destino)


func _disparar_rayo() -> void:
	_rayo_activo = true
	_actualizar_geometria_rayo()
	if rayo_visual:
		rayo_visual.visible = true
		rayo_visual.modulate = Color(1.3, 1.6, 1.3, 1.0)
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_aura_rayo"):
		GestorGlobal.reproducir_sfx_aura_rayo()


func _ocultar_rayo() -> void:
	_rayo_activo = false
	if rayo_visual:
		rayo_visual.visible = false


func _encadenar_rayo_plasma_desde(enemigo_impactado: Node2D) -> void:
	if enemigo_impactado == null or not is_instance_valid(enemigo_impactado):
		return
	var arbol = get_tree()
	if arbol == null:
		return
	var lista_enemigos = arbol.get_nodes_in_group("enemigos")
	var siguiente_blanco: Node2D = null
	var distancia_minima: float = 240.0
	var pos_origen: Vector2 = enemigo_impactado.global_position
	for otro in lista_enemigos:
		if (otro is CharacterBody2D or otro is Area2D) and is_instance_valid(otro) and otro != enemigo_impactado and not otro.is_queued_for_deletion():
			if "vida_actual" in otro and otro.vida_actual > 0.0:
				var d: float = pos_origen.distance_to(otro.global_position)
				if d < distancia_minima:
					distancia_minima = d
					siguiente_blanco = otro
	if siguiente_blanco != null:
		var pos_destino: Vector2 = siguiente_blanco.global_position
		var dano_rayo: float = poder_ataque * 0.75
		if siguiente_blanco.has_method("recibir_dano"):
			siguiente_blanco.recibir_dano(dano_rayo, self)
		var escena_raiz = _obtener_escena_actual()
		if escena_raiz != null:
			var linea_plasma: Line2D = Line2D.new()
			linea_plasma.z_index = 6
			linea_plasma.width = 3.5
			linea_plasma.default_color = Color(0.3, 1.8, 2.5, 1.0)
			var puntos: PackedVector2Array = PackedVector2Array()
			var segmentos: int = 5
			var normal: Vector2 = (pos_destino - pos_origen).orthogonal().normalized()
			puntos.append(pos_origen)
			for i in range(1, segmentos):
				var t: float = float(i) / float(segmentos)
				var p_base: Vector2 = pos_origen.lerp(pos_destino, t)
				var offset_jitter: Vector2 = normal * randf_range(-10.0, 10.0)
				puntos.append(p_base + offset_jitter)
			puntos.append(pos_destino)
			linea_plasma.points = puntos
			escena_raiz.add_child(linea_plasma)
			var script_impacto = load("res://scripts/Efectos/EfectoImpacto.gd")
			if script_impacto != null and script_impacto.has_method("crear_impacto"):
				script_impacto.crear_impacto(escena_raiz, pos_destino, Color(0.4, 1.8, 2.5), 10)
			var tw = linea_plasma.create_tween()
			tw.tween_property(linea_plasma, "modulate:a", 0.0, 0.22)
			tw.tween_callback(linea_plasma.queue_free)


# ==============================================================================
# GESTIÓN DE ANIMACIONES CON ANIMATEDSPRITE2D
# ==============================================================================
func ordenar_movimiento_a(nuevo_destino: Vector2) -> void:
	if ejecutando_cast_curar:
		tiene_movimiento_pendiente = true
		destino_movimiento_pendiente = nuevo_destino
		return
	if atacando:
		atacando = false
		_ocultar_rayo()
		objetivo_ataque_actual = null
		ultima_posicion_objetivo_ataque = Vector2.ZERO
		temporizador_ataque = minf(tiempo_entre_ataques, 0.35)
		listo_para_atacar = false
	super.ordenar_movimiento_a(nuevo_destino)


func reproducir_idle() -> void:
	if animated_sprite_2d == null or atacando:
		return
	if animated_sprite_2d.animation != "idle":
		_cambiar_estado_sprite("idle")


func reproducir_caminata() -> void:
	if animated_sprite_2d == null:
		return
	if animated_sprite_2d.animation != "move":
		_cambiar_estado_sprite("move")


func _exit_tree() -> void:
	if _tiempo_curacion_restante > 0.0 and GestorGlobal != null and GestorGlobal.has_method("detener_sfx_aura_curacion"):
		GestorGlobal.detener_sfx_aura_curacion(false)
	_cancelar_escudos_emergencia_en_aliados()
	_limpiar_santuario_inmune()
	if area_curacion_visual != null and is_instance_valid(area_curacion_visual):
		area_curacion_visual.visible = false


func _cancelar_escudos_emergencia_en_aliados() -> void:
	var arbol = get_tree()
	if arbol == null:
		return
	var aliados: Array[Node] = arbol.get_nodes_in_group("heroes")
	for aliado in aliados:
		if is_instance_valid(aliado) and aliado.has_method("remover_escudo_emergencia"):
			aliado.remover_escudo_emergencia()


func _cambiar_estado_sprite(nuevo_estado: String) -> void:
	if estado_actual_anim == nuevo_estado and animated_sprite_2d != null and animated_sprite_2d.is_playing():
		return
	estado_actual_anim = nuevo_estado
	if animated_sprite_2d == null:
		return
	if animated_sprite_2d.sprite_frames == null or not animated_sprite_2d.sprite_frames.has_animation(nuevo_estado):
		return

	# Offset básico (puedes ajustarlo por animación si lo necesitas)
	animated_sprite_2d.offset = Vector2(0, -18)
	animated_sprite_2d.scale = escala_base_sprite
	animated_sprite_2d.play(nuevo_estado)


func _al_terminar_animacion() -> void:
	if estado_actual_anim == "attack":
		_ocultar_rayo()
		atacando = false
		objetivo_ataque_actual = null
		ultima_posicion_objetivo_ataque = Vector2.ZERO
		if esta_moviendose or not velocity.is_zero_approx():
			reproducir_caminata()
		else:
			reproducir_idle()
	elif estado_actual_anim == "curar":
		ejecutando_cast_curar = false
		if tiene_movimiento_pendiente:
			tiene_movimiento_pendiente = false
			super.ordenar_movimiento_a(destino_movimiento_pendiente)
			reproducir_caminata()
		elif esta_moviendose or not velocity.is_zero_approx():
			reproducir_caminata()
		else:
			reproducir_idle()


func orientar_personaje(mirar_izquierda: bool) -> void:
	if visual == null:
		return
	var magnitud_x: float = abs(escala_base_visual.x)
	var signo: float = -magnitud_x if mirar_izquierda else magnitud_x
	visual.scale.x = signo
	visual.scale.y = escala_base_visual.y


func _tiene_mejora(clave: String) -> bool:
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor == null:
		return true
	var datos: Dictionary = gestor.asegurar_datos_progreso_heroe("dendritica")
	match clave:
		"pasiva_1":
			return bool(datos.get("pasiva_1_desbloqueada", false))
		"pasiva_2":
			return bool(datos.get("pasiva_2_desbloqueada", false))
		"mejora_activable":
			return bool(datos.get("mejora_activable_desbloqueada", false))
		"segunda_activable":
			return bool(datos.get("segunda_activable_desbloqueada", false))
	return false


var _santuario_inmune_heroes: Array[CharacterBody2D] = []

func _limpiar_santuario_inmune() -> void:
	for h in _santuario_inmune_heroes:
		if is_instance_valid(h):
			h.set("inmunidad_santuario_activa", false)
			h.modulate = Color.WHITE
	_santuario_inmune_heroes.clear()

func _esta_en_pantalla(nodo: Node2D) -> bool:
	if nodo == null or not is_instance_valid(nodo):
		return false
	var vp := get_viewport()
	if vp == null:
		return true
	var vp_rect: Rect2 = vp.get_visible_rect()
	if vp_rect.size.x <= 1.0 or vp_rect.size.y <= 1.0:
		return true
	var inv_xform: Transform2D = vp.get_canvas_transform().affine_inverse()
	var p_min := inv_xform * vp_rect.position
	var p_max := inv_xform * vp_rect.end
	var tl := Vector2(minf(p_min.x, p_max.x), minf(p_min.y, p_max.y))
	var br := Vector2(maxf(p_min.x, p_max.x), maxf(p_min.y, p_max.y))
	return Rect2(tl, br - tl).grow(48.0).has_point(nodo.global_position)

func activar_evolucion_habilidad_1() -> void:
	if not is_inside_tree():
		return
	_limpiar_santuario_inmune()
	var dur_curacion_evo: float = duracion_area_curacion + 2.5
	_tiempo_curacion_restante = maxf(_tiempo_curacion_restante, dur_curacion_evo)
	_disparar_efecto_visual_curacion(_tiempo_curacion_restante)
	if GestorGlobal != null and GestorGlobal.has_method("potenciar_primer_bucle_sfx_aura_curacion"):
		GestorGlobal.potenciar_primer_bucle_sfx_aura_curacion()
	var _arbol_grp_745_5 := get_tree()
	var _nodos_grp_745_5: Array[Node] = []
	if _arbol_grp_745_5 != null:
		_nodos_grp_745_5 = _arbol_grp_745_5.get_nodes_in_group("heroes")
	for h in _nodos_grp_745_5:
		if h is CharacterBody2D and is_instance_valid(h) and not h.is_queued_for_deletion():
			if "vida_actual" in h and float(h.get("vida_actual")) > 0.0:
				h.set("inmunidad_santuario_activa", true)
				h.modulate = Color(1.22, 1.45, 1.22, 1.0)
				_santuario_inmune_heroes.append(h as CharacterBody2D)
	var _arbol_grp_751_6 := get_tree()
	var _nodos_grp_751_6: Array[Node] = []
	if _arbol_grp_751_6 != null:
		_nodos_grp_751_6 = _arbol_grp_751_6.get_nodes_in_group("enemigos")
	for e in _nodos_grp_751_6:
		if e is Node2D and is_instance_valid(e) and not e.is_queued_for_deletion():
			if "vida_actual" in e and float(e.get("vida_actual")) <= 0.0:
				continue
			if _esta_en_pantalla(e as Node2D) and e.has_method("aplicar_vulnerabilidad_enzimatica"):
				e.aplicar_vulnerabilidad_enzimatica(_tiempo_curacion_restante)
