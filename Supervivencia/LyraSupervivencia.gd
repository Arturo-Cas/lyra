# ==============================================================================
# SCRIPT DE LA HEROÍNA LYRA: Lyra.gd (SISTEMA HÍBRIDO CON ANIMATEDSPRITE2D)
# ==============================================================================
extends "res://scripts/Heroe.gd"
class_name HeroinaLyraSupervivencia
@onready var animated_sprite_2d: AnimatedSprite2D = $Visual/AnimatedSprite2D
# --- RECURSOS PRECARGADOS ---
const ESCENA_PROYECTIL = preload("res://escenas/ProyectilOrganico.tscn")
const SHADER_AURA_ORGANICA = preload("res://shaders/aura_organica.gdshader")
# --- REFERENCIAS A NODOS ---
@onready var visual: Node2D = get_node_or_null("Visual")
@onready var animation_player: AnimationPlayer = get_node_or_null("AnimationPlayer")
@onready var punto_disparo: Marker2D = get_node_or_null("PuntoDisparo")
@onready var hitbox_melee: Area2D = get_node_or_null("HitboxMelee")
@onready var sensor_enemigos: Area2D = get_node_or_null("SensorEnemigos")
@onready var aura_desatada: CPUParticles2D = get_node_or_null("AuraDesatada")
# --- VARIABLES DE CONTROL INTERNO ---
var material_aura: ShaderMaterial = null
var estado_actual_anim: String = ""
## Control de la sub-habilidad de ráfaga de flechas en estado Desatada
var ejecutando_rafaga: bool = false
var flechas_restantes_rafaga: int = 0
var temporizador_rafaga: float = 0.0
const INTERVALO_FLECHA_RAFAGA: float = 0.12
const TOTAL_FLECHAS_RAFAGA: int = 5
## Tiempo de recarga específico para la Ráfaga de Flechas en modo Desatada
const COOLDOWN_RAFAGA: float = 6.0
var cooldown_rafaga_restante: float = 0.0
## Control de teletransportación para mejora de Desatada
var teletransportando: bool = false
## Control de Instinto de Cazadora (aumento breve de velocidad de ataque con cooldown)
var _contador_instinto_cazadora: int = 0
var _cd_instinto_cazadora: float = 0.0
var _tiempo_buff_instinto: float = 0.0
var _tiempo_ataque_base_instinto: float = -1.0
# Escala base leída del editor (para respetar el 0.1 u otro valor que pongas)
var escala_base_visual: Vector2 = Vector2.ONE
var escala_base_sprite: Vector2 = Vector2.ONE
func _ready() -> void:
	alcance_cuerpo_a_cuerpo = 55.0
	alcance_distancia = 200.0
	super._ready()
	if animated_sprite_2d != null:
		animated_sprite_2d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		escala_base_sprite = animated_sprite_2d.scale
	if visual != null:
		escala_base_visual = visual.scale
	_inicializar_shader_aura()
	if aura_desatada != null:
		aura_desatada.emitting = false
		aura_desatada.visible = false
	if hitbox_melee != null:
		hitbox_melee.monitoring = false
	if animated_sprite_2d != null:
		animated_sprite_2d.animation_finished.connect(_al_terminar_animacion)
	_cambiar_estado_sprite("idle")
func _physics_process(delta: float) -> void:
	var esta_totalmente_inmovil: bool = (not esta_moviendose) and velocity.is_zero_approx()
	if cooldown_rafaga_restante > 0.0:
		cooldown_rafaga_restante -= delta
		if cooldown_rafaga_restante <= 0.0:
			cooldown_rafaga_restante = 0.0
	if _cd_instinto_cazadora > 0.0:
		_cd_instinto_cazadora = maxf(0.0, _cd_instinto_cazadora - delta)
	if _tiempo_buff_instinto > 0.0:
		_tiempo_buff_instinto -= delta
		if _tiempo_buff_instinto <= 0.0:
			_tiempo_buff_instinto = 0.0
			_tiempo_ataque_base_instinto = -1.0
			var factor_desatada: float = multiplicador_cadencia_desatada if desatada_activa else 1.0
			tiempo_entre_ataques = maxf(0.28, tiempo_ataques_base * factor_desatada)
	if not esta_totalmente_inmovil:
		listo_para_atacar = false
		if modo_combate_actual != ModoCombate.REPOSO:
			modo_combate_actual = ModoCombate.REPOSO
		ejecutando_rafaga = false
		if abs(velocity.x) > 0.01:
			orientar_personaje(velocity.x < 0.0)
		reproducir_caminata()
	else:
		if ejecutando_rafaga:
			_procesar_rafaga_flechas(delta)
		else:
			if enemigo_objetivo != null and is_instance_valid(enemigo_objetivo) and not enemigo_objetivo.is_queued_for_deletion():
				var dir_x: float = enemigo_objetivo.global_position.x - global_position.x
				if abs(dir_x) > 0.1:
					orientar_personaje(dir_x < 0.0)
			reproducir_idle()
	super._physics_process(delta)
	_actualizar_aura_material()
func procesar_estado_combate(delta: float) -> void:
	var esta_totalmente_inmovil: bool = (not esta_moviendose) and velocity.is_zero_approx()
	if not esta_totalmente_inmovil or ejecutando_rafaga:
		listo_para_atacar = false
		return
	if temporizador_ataque > 0.0:
		temporizador_ataque -= delta
		if temporizador_ataque <= 0.0:
			temporizador_ataque = 0.0
			listo_para_atacar = true
	else:
		listo_para_atacar = true
	if enemigo_objetivo != null and is_instance_valid(enemigo_objetivo) and not enemigo_objetivo.is_queued_for_deletion():
		if has_method("puede_atacar_a_enemigo") and not call("puede_atacar_a_enemigo", enemigo_objetivo):
			enemigo_objetivo = null
			cambiar_modo_combate(ModoCombate.REPOSO)
			return
		var dist: float = enemigo_objetivo.obtener_distancia_a_punto(global_position) if enemigo_objetivo.has_method("obtener_distancia_a_punto") else global_position.distance_to(enemigo_objetivo.global_position)
		var rango_dist_disp: float = alcance_distancia
		var en_isla: bool = false
		if has_method("esta_sobre_isla_flotante") and call("esta_sobre_isla_flotante") != "":
			en_isla = true
			rango_dist_disp = maxf(rango_dist_disp, 450.0)
		
		var es_jefe: bool = ("es_extremidad_jefe" in enemigo_objetivo and enemigo_objetivo.es_extremidad_jefe)
		
		var debe_usar_daga: bool = (dist <= alcance_cuerpo_a_cuerpo) and not es_jefe
		if debe_usar_daga:
			if modo_combate_actual != ModoCombate.CUERPO_DAGA:
				modo_combate_actual = ModoCombate.CUERPO_DAGA
				temporizador_ataque = 0.0
				listo_para_atacar = true
			if listo_para_atacar:
				ejecutar_ataque_a_objetivo(enemigo_objetivo)
		elif dist <= rango_dist_disp:
			if modo_combate_actual != ModoCombate.DISTANCIA_BALLESTA and modo_combate_actual != ModoCombate.CUERPO_DAGA:
				cambiar_modo_combate(ModoCombate.DISTANCIA_BALLESTA)
			if listo_para_atacar:
				ejecutar_ataque_a_objetivo(enemigo_objetivo)
func ejecutar_ataque_a_objetivo(objetivo: Node2D) -> bool:
	var esta_totalmente_inmovil: bool = (not esta_moviendose) and velocity.is_zero_approx()
	if not esta_totalmente_inmovil or not listo_para_atacar or ejecutando_rafaga:
		return false
	if objetivo == null or not is_instance_valid(objetivo) or objetivo.is_queued_for_deletion():
		return false
	var distancia: float = objetivo.obtener_distancia_a_punto(global_position) if objetivo.has_method("obtener_distancia_a_punto") else global_position.distance_to(objetivo.global_position)
	var es_jefe: bool = ("es_extremidad_jefe" in objetivo and objetivo.es_extremidad_jefe)
	var dir_x: float = objetivo.global_position.x - global_position.x
	if abs(dir_x) > 0.1:
		orientar_personaje(dir_x < 0.0)
	var en_isla: bool = false
	if has_method("esta_sobre_isla_flotante") and call("esta_sobre_isla_flotante") != "":
		en_isla = true
	var rango_max_disp: float = maxf(alcance_distancia, 450.0) if en_isla else alcance_distancia
	if distancia <= alcance_cuerpo_a_cuerpo and not es_jefe:
		modo_combate_actual = ModoCombate.CUERPO_DAGA
		reproducir_animacion_ataque_daga()
		if desatada_activa:
			var t_sfx = get_tree().create_timer(0.42)
			t_sfx.timeout.connect(func():
				if is_instance_valid(self) and vida_actual > 0.0 and not esta_moviendose:
					if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_lyra_mele"):
						GestorGlobal.reproducir_sfx_lyra_mele()
			)
		else:
			if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_lyra_mele"):
				GestorGlobal.reproducir_sfx_lyra_mele()
		contador_ataques_melee += 1
		var tiene_pasiva_combate: bool = _tiene_mejora("pasiva_1")
		var es_tercer_golpe: bool = (contador_ataques_melee % 3 == 0)
		var debe_envenenar: bool = (tiene_pasiva_combate and es_tercer_golpe) or (tiene_pasiva_combate and desatada_activa)
		if objetivo.has_method("recibir_dano"):
			objetivo.recibir_dano(poder_ataque, self)
		aplicar_robo_de_vida(poder_ataque)
		if debe_envenenar and objetivo.has_method("aplicar_veneno"):
			objetivo.aplicar_veneno(_calcular_dano_veneno(), 3.5)
			print("[Lyra] ¡Corte de Daga envenenó a %s! (Golpe #%d | Desatada: %s)" % [objetivo.name, contador_ataques_melee, desatada_activa])
	elif distancia <= rango_max_disp:
		modo_combate_actual = ModoCombate.DISTANCIA_BALLESTA
		reproducir_animacion_disparo_ballesta()
		contador_ataques_distancia += 1
		var tiene_pasiva_combate_distancia: bool = _tiene_mejora("pasiva_1")
		var es_tercer_disparo: bool = (contador_ataques_distancia % 3 == 0) and tiene_pasiva_combate_distancia
		var veneno_en_proyectil: bool = false
		_disparar_proyectil_hacia(objetivo, poder_ataque, es_tercer_disparo, veneno_en_proyectil)
	else:
		modo_combate_actual = ModoCombate.REPOSO
		return false
	ataque_ejecutado.emit(poder_ataque, global_position)
	temporizador_ataque = tiempo_entre_ataques
	listo_para_atacar = false
	_registrar_ataque_instinto_cazadora()
	return true


func _registrar_ataque_instinto_cazadora() -> void:
	if GestorGlobal == null or not GestorGlobal.has_method("esta_evolucion_habilidad_activa") or not GestorGlobal.esta_evolucion_habilidad_activa("lyra", "pasiva_1"):
		return
	_contador_instinto_cazadora += 1
	if _contador_instinto_cazadora % 3 == 0 and _cd_instinto_cazadora <= 0.0 and _tiempo_buff_instinto <= 0.0:
		_tiempo_ataque_base_instinto = tiempo_entre_ataques
		tiempo_entre_ataques = maxf(0.28, tiempo_entre_ataques * 0.80)
		_tiempo_buff_instinto = 2.5
		_cd_instinto_cazadora = 8.0
		var escena_raiz = _obtener_escena_actual()
		if escena_raiz != null:
			var script_num = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
			if script_num != null and script_num.has_method("crear_texto"):
				script_num.crear_texto(escena_raiz, global_position + Vector2(0.0, -48.0), "¡VEL+!", Color(1.0, 0.90, 0.35), 11)


## Evolución Pasiva 2 de Lyra (Cosecha Desatada): +2 PV máx. por baja en Desatada (tope +150 PV máx.)
const GANANCIA_HP_COSECHA_DESATADA: float = 2.0
const TOPE_HP_COSECHA_DESATADA: float = 150.0
var _bono_hp_cosecha_sup: float = 0.0
func notificar_enemigo_eliminado(_enemigo: Node) -> void:
	super.notificar_enemigo_eliminado(_enemigo)
	if desatada_activa and GestorGlobal != null and GestorGlobal.has_method("esta_evolucion_habilidad_activa") and GestorGlobal.esta_evolucion_habilidad_activa("lyra", "pasiva_2"):
		if _bono_hp_cosecha_sup >= TOPE_HP_COSECHA_DESATADA:
			return
		var aumento_hp: float = minf(GANANCIA_HP_COSECHA_DESATADA, TOPE_HP_COSECHA_DESATADA - _bono_hp_cosecha_sup)
		if aumento_hp <= 0.0:
			return
		_bono_hp_cosecha_sup += aumento_hp
		vida_maxima += aumento_hp
		vida_actual = minf(vida_maxima, vida_actual + aumento_hp)
		actualizar_interfaz_visual()
func _obtener_posicion_disparo() -> Vector2:
	var mirar_izq: bool = (visual != null and visual.scale.x < 0.0)
	var signo_x: float = -1.0 if mirar_izq else 1.0
	if desatada_activa:
		return global_position + Vector2(25.0 * signo_x, -23.0)
	else:
		if punto_disparo != null:
			return punto_disparo.global_position
		return global_position + Vector2(25.0 * signo_x, -23.0)
func _calcular_dano_veneno() -> float:
	return 75.0 + float(maxi(0, nivel - 1)) * 15.0


func _disparar_proyectil_hacia(objetivo: Node2D, dano: float, es_tercero: bool, con_veneno: bool) -> void:
	if ESCENA_PROYECTIL == null:
		return
	var instancia_saeta = ESCENA_PROYECTIL.instantiate() as Area2D
	if instancia_saeta == null:
		return
	var arbol = get_tree()
	var contenedor_proyectiles = null
	if arbol != null and arbol.current_scene != null:
		contenedor_proyectiles = arbol.current_scene.get_node_or_null("ContenedorProyectiles")
	if contenedor_proyectiles != null:
		contenedor_proyectiles.add_child(instancia_saeta)
	else:
		var contenedor = get_parent()
		if contenedor != null:
			contenedor.add_child(instancia_saeta)
		elif arbol != null and arbol.current_scene != null:
			arbol.current_scene.add_child(instancia_saeta)
	var spawn_pos: Vector2 = _obtener_posicion_disparo()
	var centro_objetivo: Vector2 = objetivo.global_position
	if objetivo.has_node("ColisionVortice"):
		centro_objetivo = objetivo.get_node("ColisionVortice").global_position
	elif objetivo.has_node("ColisionFisicaTentaculo"):
		centro_objetivo = objetivo.get_node("ColisionFisicaTentaculo").global_position
	elif objetivo.has_node("ColisionFisicaGarra"):
		centro_objetivo = objetivo.get_node("ColisionFisicaGarra").global_position
	elif objetivo.has_node("ColisionCircular"):
		centro_objetivo = objetivo.get_node("ColisionCircular").global_position
	elif objetivo.has_node("CollisionShape2D"):
		centro_objetivo = objetivo.get_node("CollisionShape2D").global_position
	elif not (objetivo is Area2D):
		centro_objetivo += Vector2(0.0, -14.0)
	var dir_disparo: Vector2 = spawn_pos.direction_to(centro_objetivo)
	if instancia_saeta.has_method("disparar"):
		instancia_saeta.disparar(spawn_pos, dir_disparo, dano, es_tercero, con_veneno, desatada_activa, self, objetivo)
	else:
		instancia_saeta.global_position = spawn_pos
		instancia_saeta.direccion_vuelo = dir_disparo
		instancia_saeta.rotation = dir_disparo.angle()
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_lyra_arco"):
		GestorGlobal.reproducir_sfx_lyra_arco()
func activar_habilidad() -> bool:
	if acciones_desactivadas or modo_marcha_victoria or vida_actual <= 0.0:
		return false
	if desatada_activa or not habilidad_lista:
		return false
	habilidad_lista = false
	ejecutar_habilidad_desatada()
	tiempo_recarga_actual = 0.0
	habilidad_activada.emit("Desatada", duracion_desatada)
	return true
func activar_segunda_habilidad() -> bool:
	if acciones_desactivadas or modo_marcha_victoria or vida_actual <= 0.0:
		return false
	if not _tiene_mejora("segunda_activable"):
		print("[Lyra] La segunda activable (Ráfaga de Flechas) no está desbloqueada aún.")
		return false
	if ejecutando_rafaga or cooldown_rafaga_restante > 0.0:
		return false
	var esta_totalmente_inmovil: bool = (not esta_moviendose) and velocity.is_zero_approx()
	if not esta_totalmente_inmovil:
		print("[Lyra] No puede lanzar ráfaga mientras camina.")
		return false
	actualizar_enemigo_en_rango()
	if enemigo_objetivo == null or not is_instance_valid(enemigo_objetivo) or enemigo_objetivo.is_queued_for_deletion():
		print("[Lyra] Ráfaga no activada: no hay ningún enemigo en rango.")
		return false
	var dist: float = enemigo_objetivo.obtener_distancia_a_punto(global_position) if enemigo_objetivo.has_method("obtener_distancia_a_punto") else global_position.distance_to(enemigo_objetivo.global_position)
	var es_jefe: bool = ("es_extremidad_jefe" in enemigo_objetivo and enemigo_objetivo.es_extremidad_jefe)
	var en_isla_rafaga: bool = (has_method("esta_sobre_isla_flotante") and call("esta_sobre_isla_flotante") != "")
	var rango_max_rafaga: float = maxf(alcance_distancia, 450.0) if (en_isla_rafaga and es_jefe) else alcance_distancia
	if dist > rango_max_rafaga:
		print("[Lyra] Ráfaga no activada: enemigo fuera del alcance de distancia.")
		return false
	iniciar_rafaga_flechas()
	aplicar_reloj_mitosis_hab2()
	segunda_habilidad_activada.emit("Ráfaga de Flechas", COOLDOWN_RAFAGA)
	return true
func iniciar_rafaga_flechas() -> void:
	ejecutando_rafaga = true
	cooldown_rafaga_restante = COOLDOWN_RAFAGA
	flechas_restantes_rafaga = TOTAL_FLECHAS_RAFAGA
	temporizador_rafaga = 0.0
	var anim_ataque: String = "desatada_attack_ranged" if desatada_activa else "attack_ranged"
	_cambiar_estado_sprite(anim_ataque)
	if animated_sprite_2d != null:
		animated_sprite_2d.speed_scale = 1.8
	print("[Lyra] ¡Iniciando RÁFAGA DE FLECHAS! (Cooldown: ", COOLDOWN_RAFAGA, "s)")
func _procesar_rafaga_flechas(delta: float) -> void:
	temporizador_rafaga -= delta
	if temporizador_rafaga <= 0.0 and flechas_restantes_rafaga > 0:
		temporizador_rafaga = INTERVALO_FLECHA_RAFAGA
		flechas_restantes_rafaga -= 1
		var objetivo_blanco: Node2D = enemigo_objetivo if (enemigo_objetivo != null and is_instance_valid(enemigo_objetivo)) else null
		if objetivo_blanco == null:
			actualizar_enemigo_en_rango()
			objetivo_blanco = enemigo_objetivo
		if objetivo_blanco != null and is_instance_valid(objetivo_blanco):
			var dir_x: float = objetivo_blanco.global_position.x - global_position.x
			if abs(dir_x) > 0.1:
				orientar_personaje(dir_x < 0.0)
			var evo_a2: bool = GestorGlobal != null and GestorGlobal.has_method("esta_evolucion_habilidad_activa") and GestorGlobal.esta_evolucion_habilidad_activa("lyra", "segunda_activable")
			var dano_rafaga: float = poder_ataque * 0.80 + (vida_maxima * 0.04 if evo_a2 else 0.0)
			var es_ultimo: bool = (flechas_restantes_rafaga == 0)
			_disparar_abanico_rafaga(objetivo_blanco, dano_rafaga, es_ultimo)
		else:
			flechas_restantes_rafaga = 0
		if flechas_restantes_rafaga <= 0:
			ejecutando_rafaga = false
			if animated_sprite_2d != null:
				animated_sprite_2d.speed_scale = 1.0
			estado_actual_anim = ""
			if desatada_activa:
				if esta_moviendose or not velocity.is_zero_approx():
					_cambiar_estado_sprite("desatada_run")
				else:
					_cambiar_estado_sprite("desatada_idle")
			else:
				if esta_moviendose or not velocity.is_zero_approx():
					_cambiar_estado_sprite("walk")
				else:
					_cambiar_estado_sprite("idle")
func _disparar_abanico_rafaga(objetivo: Node2D, dano: float, es_tercero: bool) -> void:
	if ESCENA_PROYECTIL == null or objetivo == null or not is_instance_valid(objetivo):
		return
	var arbol = get_tree()
	var contenedor_proyectiles = arbol.current_scene.get_node_or_null("ContenedorProyectiles") if (arbol != null and arbol.current_scene != null) else null
	var spawn_pos: Vector2 = _obtener_posicion_disparo()
	var centro_objetivo: Vector2 = objetivo.global_position
	if objetivo.has_node("ColisionVortice"):
		centro_objetivo = objetivo.get_node("ColisionVortice").global_position
	elif objetivo.has_node("ColisionFisicaTentaculo"):
		centro_objetivo = objetivo.get_node("ColisionFisicaTentaculo").global_position
	elif objetivo.has_node("ColisionFisicaGarra"):
		centro_objetivo = objetivo.get_node("ColisionFisicaGarra").global_position
	elif objetivo.has_node("ColisionCircular"):
		centro_objetivo = objetivo.get_node("ColisionCircular").global_position
	elif objetivo.has_node("CollisionShape2D"):
		centro_objetivo = objetivo.get_node("CollisionShape2D").global_position
	elif not (objetivo is Area2D):
		centro_objetivo += Vector2(0.0, -14.0)
	var dir_base: Vector2 = spawn_pos.direction_to(centro_objetivo)
	var evo_a2: bool = GestorGlobal != null and GestorGlobal.has_method("esta_evolucion_habilidad_activa") and GestorGlobal.esta_evolucion_habilidad_activa("lyra", "segunda_activable")
	var angulos := [-0.14, 0.0, 0.14] if evo_a2 else [0.0]
	for ang in angulos:
		var instancia_saeta = ESCENA_PROYECTIL.instantiate() as Area2D
		if instancia_saeta == null:
			continue
		if contenedor_proyectiles != null:
			contenedor_proyectiles.add_child(instancia_saeta)
		elif get_parent() != null:
			get_parent().add_child(instancia_saeta)
		elif arbol != null and arbol.current_scene != null:
			arbol.current_scene.add_child(instancia_saeta)
		var dir_rot: Vector2 = dir_base.rotated(ang)
		var dano_flecha: float = dano if ang == 0.0 else (poder_ataque * 0.45 + (vida_maxima * 0.04 if evo_a2 else 0.0))
		if instancia_saeta.has_method("disparar"):
			instancia_saeta.disparar(spawn_pos, dir_rot, dano_flecha, es_tercero and ang == 0.0, false, desatada_activa, self, objetivo if ang == 0.0 else null)
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_lyra_arco"):
		GestorGlobal.reproducir_sfx_lyra_arco()


func _disparar_proyectil_ciego(dano: float, es_tercero: bool, con_veneno: bool) -> void:
	if ESCENA_PROYECTIL == null:
		return
	var instancia_saeta = ESCENA_PROYECTIL.instantiate() as Area2D
	if instancia_saeta == null:
		return
	var arbol = get_tree()
	var contenedor_proyectiles = null
	if arbol != null and arbol.current_scene != null:
		contenedor_proyectiles = arbol.current_scene.get_node_or_null("ContenedorProyectiles")
	if contenedor_proyectiles != null:
		contenedor_proyectiles.add_child(instancia_saeta)
	else:
		var contenedor = get_parent()
		if contenedor != null:
			contenedor.add_child(instancia_saeta)
		elif arbol != null and arbol.current_scene != null:
			arbol.current_scene.add_child(instancia_saeta)
	var spawn_pos: Vector2 = _obtener_posicion_disparo()
	var dir_disparo: Vector2 = Vector2(-1.0 if (visual != null and visual.scale.x < 0.0) else 1.0, 0.0)
	if instancia_saeta.has_method("disparar"):
		instancia_saeta.disparar(spawn_pos, dir_disparo, dano, es_tercero, con_veneno, desatada_activa, self)
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_lyra_arco"):
		GestorGlobal.reproducir_sfx_lyra_arco()
func ejecutar_habilidad_desatada() -> void:
	super.ejecutar_habilidad_desatada()
	modulate = Color.WHITE
	if esta_moviendose:
		_cambiar_estado_sprite("desatada_run")
	else:
		_cambiar_estado_sprite("desatada_idle")
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("reproducir_sfx_lyra_desatada"):
		gestor.reproducir_sfx_lyra_desatada()
	var nv_sf: int = _obtener_nivel_perk_sup_o_global("sobrecarga_final")
	if nv_sf > 0:
		var crit_bono: float = 0.65 if nv_sf >= 2 else 0.35
		var vel_bono: float = 0.50 if nv_sf >= 2 else 0.30
		var _arbol_grp_431_1 := get_tree()
		var heroes: Array[Node] = []
		if _arbol_grp_431_1 != null:
			heroes = _arbol_grp_431_1.get_nodes_in_group("heroes")
		for h in heroes:
			if h != null and is_instance_valid(h) and h.has_method("activar_sobrecarga_final"):
				h.activar_sobrecarga_final(duracion_desatada, crit_bono, vel_bono)

func _tiene_perk_sup_o_global(id_perk: String) -> bool:
	return _obtener_nivel_perk_sup_o_global(id_perk) > 0

func _obtener_nivel_perk_sup_o_global(id_perk: String) -> int:
	var arbol_perk: SceneTree = get_tree()
	var sc = arbol_perk.current_scene if arbol_perk != null else null
	if sc != null and sc.has_method("obtener_nivel_perk_supervivencia"):
		return int(sc.call("obtener_nivel_perk_supervivencia", id_perk))
	if sc != null and sc.has_method("tiene_perk_supervivencia") and bool(sc.call("tiene_perk_supervivencia", id_perk)):
		return 1
	var g = get_node_or_null("/root/GestorGlobal")
	if g != null and g.has_method("tiene_mejora_perk") and g.tiene_mejora_perk(id_perk):
		return 1
	return 0
func desactivar_desatada() -> void:
	_finalizar_crono_desatada()
	super.desactivar_desatada()
	ejecutando_rafaga = false
	if animated_sprite_2d != null:
		animated_sprite_2d.speed_scale = 1.0
	tiempo_recarga_actual = tiempo_recarga_habilidad
	habilidad_lista = false
	var _arbol_grp_458_2 := get_tree()
	var heroes: Array[Node] = []
	if _arbol_grp_458_2 != null:
		heroes = _arbol_grp_458_2.get_nodes_in_group("heroes")
	for h in heroes:
		if h != null and is_instance_valid(h) and h.has_method("desactivar_sobrecarga_final"):
			h.desactivar_sobrecarga_final()
	if esta_moviendose:
		_cambiar_estado_sprite("walk")
	else:
		_cambiar_estado_sprite("idle")
func reproducir_idle() -> void:
	if animated_sprite_2d == null or ejecutando_rafaga:
		return
	var anim_idle: String = "desatada_idle" if desatada_activa else "idle"
	var anim_actual: String = animated_sprite_2d.animation
	var ataques_activos: Array = ["desatada_attack_ranged", "desatada_attack_melee", "attack_ranged", "attack_melee"]
	if animated_sprite_2d.is_playing() and (anim_actual in ataques_activos):
		return
	if anim_actual != anim_idle:
		_cambiar_estado_sprite(anim_idle)
func reproducir_caminata() -> void:
	if animated_sprite_2d == null:
		return
	var anim_walk: String = "desatada_run" if desatada_activa else "walk"
	var anim_actual: String = animated_sprite_2d.animation
	if anim_actual != anim_walk:
		_cambiar_estado_sprite(anim_walk)
func reproducir_animacion_disparo_ballesta() -> void:
	var anim_ataque: String = "desatada_attack_ranged" if desatada_activa else "attack_ranged"
	_cambiar_estado_sprite(anim_ataque)
func reproducir_animacion_ataque_daga() -> void:
	var anim_ataque: String = "desatada_attack_melee" if desatada_activa else "attack_melee"
	_cambiar_estado_sprite(anim_ataque)
func _cambiar_estado_sprite(nuevo_estado: String) -> void:
	if estado_actual_anim == nuevo_estado and animated_sprite_2d != null and animated_sprite_2d.is_playing():
		return
	estado_actual_anim = nuevo_estado
	if animated_sprite_2d == null:
		return
	if animated_sprite_2d.sprite_frames == null or not animated_sprite_2d.sprite_frames.has_animation(nuevo_estado):
		return
	# Solo ajusta offset. La escala se respeta del editor.
	if nuevo_estado in ["attack_ranged", "attack_melee"]:
		if nuevo_estado == "attack_ranged":
			animated_sprite_2d.offset = Vector2(0, -18)
		else:
			animated_sprite_2d.offset = Vector2(0, -16)
	elif nuevo_estado == "desatada_attack_melee":
		animated_sprite_2d.offset = Vector2(-4, -23)
	elif nuevo_estado == "desatada_attack_ranged":
		animated_sprite_2d.offset = Vector2(-8, -26)
	else:
		animated_sprite_2d.offset = Vector2(0, -17)
	animated_sprite_2d.scale = escala_base_sprite
	animated_sprite_2d.play(nuevo_estado)
func _al_terminar_animacion() -> void:
	if ejecutando_rafaga:
		var anim_rafaga: String = "desatada_attack_ranged" if desatada_activa else "attack_ranged"
		if animated_sprite_2d != null and animated_sprite_2d.sprite_frames != null and animated_sprite_2d.sprite_frames.has_animation(anim_rafaga):
			animated_sprite_2d.play(anim_rafaga)
		return
	if esta_moviendose or not velocity.is_zero_approx():
		modo_combate_actual = ModoCombate.REPOSO
		reproducir_caminata()
	else:
		var sigue_con_blanco: bool = (enemigo_objetivo != null and is_instance_valid(enemigo_objetivo) and not enemigo_objetivo.is_queued_for_deletion())
		if not sigue_con_blanco:
			modo_combate_actual = ModoCombate.REPOSO
		reproducir_idle()
func orientar_personaje(mirar_izquierda: bool) -> void:
	if visual == null:
		return
	var mult_sel: float = 1.12 if esta_seleccionado else 1.0
	var magnitud_x: float = abs(escala_base_visual.x) * mult_sel
	var signo: float = -magnitud_x if mirar_izquierda else magnitud_x
	visual.scale.x = signo
	visual.scale.y = escala_base_visual.y * mult_sel
	if punto_disparo != null:
		punto_disparo.position.x = absf(punto_disparo.position.x) * (1.0 if not mirar_izquierda else -1.0)
func _inicializar_shader_aura() -> void:
	if SHADER_AURA_ORGANICA != null:
		material_aura = ShaderMaterial.new()
		material_aura.shader = SHADER_AURA_ORGANICA
		material_aura.set_shader_parameter("color_flama_centro", Color(0.12, 0.55, 1.15, 0.85))
		material_aura.set_shader_parameter("color_flama_borde", Color(0.02, 0.18, 0.65, 0.0))
		material_aura.set_shader_parameter("multiplicador_brillo", 1.35)
		material_aura.set_shader_parameter("velocidad_ascenso", 3.2)
		material_aura.set_shader_parameter("velocidad_turbulencia", 3.8)
		material_aura.set_shader_parameter("escala_ruido", 14.0)
		material_aura.set_shader_parameter("distancia_desborde", 6.0)
func _actualizar_aura_material() -> void:
	var debe_tener_aura: bool = desatada_activa and estado_actual_anim.begins_with("desatada_")
	if aura_desatada != null:
		if aura_desatada.visible or aura_desatada.emitting:
			aura_desatada.emitting = false
			aura_desatada.visible = false
	if animated_sprite_2d == null:
		return
	if sobrecarga_final_activa:
		if animated_sprite_2d.material != _material_contorno_sobrecarga or _material_contorno_sobrecarga == null:
			_aplicar_contorno_sobrecarga_final()
		return
	if debe_tener_aura:
		if not sobrecarga_final_activa and not esta_seleccionado and animated_sprite_2d.material != material_aura:
			animated_sprite_2d.material = material_aura
		if material_aura != null:
			material_aura.set_shader_parameter("multiplicador_brillo", 0.5 if esta_invisible else 1.35)
	else:
		if not sobrecarga_final_activa and not esta_seleccionado and animated_sprite_2d.material != null:
			animated_sprite_2d.material = null
func _tiene_mejora(clave: String) -> bool:
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor == null:
		return true
	var datos: Dictionary = gestor.asegurar_datos_progreso_heroe("lyra")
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
func ordenar_movimiento_a(nuevo_destino: Vector2) -> void:
	if teletransportando:
		return
	if ejecutando_rafaga:
		ejecutando_rafaga = false
		if animated_sprite_2d != null:
			animated_sprite_2d.speed_scale = 1.0
	var distancia_a_destino: float = global_position.distance_to(nuevo_destino)
	var tiene_mejora_teleport: bool = _tiene_mejora("mejora_activable")
	if desatada_activa and tiene_mejora_teleport and distancia_a_destino > alcance_distancia:
		_ejecutar_teletransportacion_desatada(nuevo_destino)
	else:
		super.ordenar_movimiento_a(nuevo_destino)
func _posicion_teletransporte_libre(espacio: PhysicsDirectSpaceState2D, query: PhysicsShapeQueryParameters2D, pos: Vector2, offset_col: Vector2) -> bool:
	query.transform = Transform2D(0.0, pos + offset_col)
	return espacio.intersect_shape(query, 1).is_empty()


func _calcular_destino_seguro_teletransporte(origen: Vector2, destino_deseado: Vector2) -> Vector2:
	var destino: Vector2 = destino_deseado
	var escena := _obtener_escena_actual()
	if escena != null and "MAPA_ANCHO" in escena and "MAPA_ALTO" in escena and "MARGEN_JUGABLE" in escena:
		var m: float = float(escena.get("MARGEN_JUGABLE"))
		var w: float = float(escena.get("MAPA_ANCHO"))
		var h: float = float(escena.get("MAPA_ALTO"))
		destino.x = clampf(destino.x, m + 20.0, w - m - 20.0)
		destino.y = clampf(destino.y, m + 38.0, h - m - 20.0)

	var mundo := get_world_2d()
	var col_nodo := get_node_or_null("ColisionCircular") as CollisionShape2D
	if mundo == null or col_nodo == null or col_nodo.shape == null:
		return destino

	var espacio: PhysicsDirectSpaceState2D = mundo.direct_space_state
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = col_nodo.shape
	query.collision_mask = 1 # Capa Obstaculos (paredes, bordes del mapa y pilares)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.margin = 4.0
	var offset_col: Vector2 = col_nodo.position

	if _posicion_teletransporte_libre(espacio, query, destino, offset_col):
		return destino

	var dist_total: float = origen.distance_to(destino)
	if dist_total > 1.0:
		var paso: float = 6.0
		var num_pasos: int = int(ceilf(dist_total / paso))
		for i in range(1, num_pasos + 1):
			var t: float = clampf(float(i) * paso / dist_total, 0.0, 1.0)
			var cand: Vector2 = destino.lerp(origen, t)
			if _posicion_teletransporte_libre(espacio, query, cand, offset_col):
				return cand

	for radio in [12.0, 24.0, 36.0, 48.0]:
		for k in range(8):
			var ang: float = float(k) * (TAU / 8.0)
			var cand_r: Vector2 = destino + Vector2(cos(ang), sin(ang)) * radio
			if _posicion_teletransporte_libre(espacio, query, cand_r, offset_col):
				return cand_r

	return origen


func _ejecutar_teletransportacion_desatada(destino_final: Vector2) -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	teletransportando = true
	esta_moviendose = false
	velocity = Vector2.ZERO
	var origen: Vector2 = global_position
	var destino_seguro: Vector2 = _calcular_destino_seguro_teletransporte(origen, destino_final)
	var trayecto: Vector2 = destino_seguro - origen
	var distancia: float = trayecto.length()
	var direccion_norm: Vector2 = trayecto.normalized() if distancia > 0.001 else Vector2.RIGHT
	if visual != null and abs(direccion_norm.x) > 0.1:
		var mult_sel: float = 1.12 if esta_seleccionado else 1.0
		var magnitud_x: float = abs(escala_base_visual.x) * mult_sel
		visual.scale.x = -magnitud_x if direccion_norm.x < 0.0 else magnitud_x
		visual.scale.y = escala_base_visual.y * mult_sel
	var num_sombras: int = clampi(int(distancia / 45.0), 3, 6)
	var parent_escena: Node = get_parent()
	if parent_escena != null and animated_sprite_2d != null and animated_sprite_2d.sprite_frames != null:
		for i in range(num_sombras + 1):
			var t: float = float(i) / float(num_sombras)
			var pos_sombra: Vector2 = origen.lerp(destino_seguro, t)
			_crear_espejismo_residual(pos_sombra, t, direccion_norm)
	var tween_dash: Tween = create_tween()
	if tween_dash == null:
		push_error("[Lyra] No se pudo crear el tween de teletransportación.")
		global_position = destino_seguro
		posicion_objetivo = destino_seguro
		teletransportando = false
		reproducir_idle()
		return
	tween_dash.set_parallel(true)
	tween_dash.tween_property(self, "global_position", destino_seguro, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if visual != null:
		var escala_base_x: float = visual.scale.x
		tween_dash.tween_property(visual, "scale", Vector2(escala_base_x * 1.35, escala_base_visual.y * 0.77), 0.04)
		tween_dash.tween_property(visual, "modulate", Color(0.4, 0.8, 1.5, 0.6), 0.04)
	await tween_dash.finished
	if not is_inside_tree() or is_queued_for_deletion():
		teletransportando = false
		return
	destino_seguro = _calcular_destino_seguro_teletransporte(origen, destino_seguro)
	global_position = destino_seguro
	posicion_objetivo = destino_seguro
	if agente_navegacion != null:
		agente_navegacion.target_position = destino_seguro
	if visual != null:
		var tween_frenada: Tween = create_tween()
		var escala_final_x: float = -abs(escala_base_visual.x) if (visual.scale.x < 0.0) else abs(escala_base_visual.x)
		if tween_frenada != null:
			tween_frenada.set_parallel(true)
			tween_frenada.tween_property(visual, "scale", Vector2(escala_final_x, escala_base_visual.y), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tween_frenada.tween_property(visual, "modulate", Color.WHITE, 0.09)
			await tween_frenada.finished
		else:
			push_error("[Lyra] No se pudo crear el tween de frenado.")
			visual.scale = Vector2(escala_final_x, escala_base_visual.y)
			visual.modulate = Color.WHITE
	teletransportando = false
	reproducir_idle()
	print("[Lyra] ¡Ghost Dash completado con espejismos residuales a: ", destino_seguro)
func _crear_espejismo_residual(pos: Vector2, factor_progreso: float, dir_avance: Vector2) -> void:
	if animated_sprite_2d == null or animated_sprite_2d.sprite_frames == null:
		return
	var parent_escena: Node = get_parent()
	if parent_escena == null or not parent_escena.is_inside_tree():
		return
	var sombra: Sprite2D = Sprite2D.new()
	if animated_sprite_2d.sprite_frames.has_animation(animated_sprite_2d.animation):
		var frame_texture = animated_sprite_2d.sprite_frames.get_frame_texture(animated_sprite_2d.animation, animated_sprite_2d.frame)
		if frame_texture != null:
			sombra.texture = frame_texture
	sombra.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sombra.global_position = pos + animated_sprite_2d.position
	sombra.z_index = z_index - 1
	# --- ESCALA CORREGIDA: usa la escala real del AnimatedSprite2D ---
	sombra.scale = animated_sprite_2d.global_scale
	var color_espectral: Color = Color(0.2, 0.8, 1.0, 0.65).lerp(Color(0.8, 0.3, 1.0, 0.5), factor_progreso)
	sombra.modulate = color_espectral
	parent_escena.add_child(sombra)
	var duracion_desvanecer: float = 0.22 + factor_progreso * 0.08
	var tween_sombra: Tween = sombra.create_tween()
	if tween_sombra == null:
		push_error("[Lyra] No se pudo crear el tween del espejismo residual.")
		sombra.queue_free()
		return
	tween_sombra.set_parallel(true)
	tween_sombra.tween_property(sombra, "global_position", sombra.global_position - dir_avance * 6.0, duracion_desvanecer).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween_sombra.tween_property(sombra, "modulate:a", 0.0, duracion_desvanecer).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween_sombra.tween_property(sombra, "scale", sombra.scale * 1.08, duracion_desvanecer)
	tween_sombra.finished.connect(func():
		if is_instance_valid(sombra):
			sombra.queue_free()
	)


var _bono_dano_crono_activo: float = 0.0
var _crono_desatada_activa_local: bool = false
var _capa_fx_crono: CanvasLayer = null
var _tween_crono_desatada: Tween = null


func _exit_tree() -> void:
	if es_inmune_al_dano and GestorGlobal != null and GestorGlobal.has_method("detener_sfx_escudo_lyra"):
		GestorGlobal.detener_sfx_escudo_lyra(false)
	_finalizar_crono_desatada()


func _finalizar_crono_desatada() -> void:
	if _tween_crono_desatada != null and _tween_crono_desatada.is_valid():
		_tween_crono_desatada.kill()
	_tween_crono_desatada = null
	if _crono_desatada_activa_local:
		_crono_desatada_activa_local = false
		var g := get_node_or_null("/root/GestorGlobal")
		if g != null and is_instance_valid(g) and "crono_desatada_activa" in g:
			g.set("crono_desatada_activa", false)
			if g.has_method("establecer_crono_audio"):
				g.call("establecer_crono_audio", false)
	if is_instance_valid(self) and _bono_dano_crono_activo > 0.0:
		poder_ataque = maxf(poder_ataque_base, poder_ataque - _bono_dano_crono_activo)
		_bono_dano_crono_activo = 0.0
	if is_instance_valid(_capa_fx_crono):
		var capa := _capa_fx_crono
		_capa_fx_crono = null
		var tint := capa.get_child(0) as ColorRect if capa.get_child_count() > 0 else null
		if capa.is_inside_tree() and not capa.is_queued_for_deletion() and tint != null:
			var tw_out: Tween = capa.create_tween()
			if tw_out != null:
				tw_out.tween_property(tint, "color:a", 0.0, 0.3)
				tw_out.tween_callback(capa.queue_free)
			else:
				capa.queue_free()
		else:
			capa.queue_free()


func activar_evolucion_habilidad_1() -> void:
	if not is_inside_tree():
		return
	_finalizar_crono_desatada()
	var dur_evo: float = duracion_desatada + 3.5
	if desatada_activa:
		temporizador_desatada = dur_evo
	var g := get_node_or_null("/root/GestorGlobal")
	if g != null:
		if g.has_method("reproducir_sfx_lyra_desatada_evolucion"):
			g.call("reproducir_sfx_lyra_desatada_evolucion")
		if "crono_desatada_activa" in g:
			g.set("crono_desatada_activa", true)
			_crono_desatada_activa_local = true
			if g.has_method("establecer_crono_audio"):
				g.call("establecer_crono_audio", true)
	_bono_dano_crono_activo = maxf(20.0, poder_ataque * 1.5)
	poder_ataque += _bono_dano_crono_activo
	var capa_fx := CanvasLayer.new()
	capa_fx.layer = 85
	capa_fx.add_to_group("fx_crono_desatada")
	var tint := ColorRect.new()
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tint.color = Color(0.08, 0.14, 0.34, 0.0)
	capa_fx.add_child(tint)
	get_tree().root.add_child(capa_fx)
	_capa_fx_crono = capa_fx
	var tw_fx: Tween = capa_fx.create_tween()
	if tw_fx != null:
		tw_fx.tween_property(tint, "color:a", 0.38, 0.22)
	else:
		push_error("[Lyra] No se pudo crear el tween de entrada del efecto crono.")
		tint.color.a = 0.38
	_tween_crono_desatada = create_tween()
	_tween_crono_desatada.tween_interval(dur_evo)
	_tween_crono_desatada.tween_callback(_finalizar_crono_desatada)
