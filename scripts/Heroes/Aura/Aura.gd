class_name HeroeAura
extends "res://scripts/Heroe.gd"

## ==============================================================================
## Aura.gd (Heroína Soporte y Táctico - Integración con Spritesheets 48x48 y Báculo)
## ==============================================================================
## Gestiona:
## 1. Animaciones basadas en Spritesheets pixel art 48x48:
##    - "idle": 10 frames (Aura Idle)
##    - "move": 8 frames (Caminar)
##    - "attack": 9 frames (Aura ataque con báculo y rayo bio-energético)
##    - "curar": 6 frames (Aura curacion)
## 2. Regla estricta de combate: Sólo ataca cuando está 100% inmóvil en el lecho vascular
##    (sin orden de marcha activa y con velocidad cero).
## 3. Combate a distancia con báculo (Rayo bioluminiscente directo):
##    - Dispara rayo visual verde neón hacia el enemigo objetivo.
## 4. Habilidad Insignia "Aura Regenerativa" (Tecla [E] o icono en HUD):
##    - Canaliza curación restaurando vida a los aliados y a sí misma.
##    - Despliega un halo verde en el suelo y partículas ascendentes bioluminiscentes.
## ==============================================================================

# --- CONSTANTES DE HOJAS DE SPRITES 48x48 ---
const TEXTURAS: Dictionary = {
	"idle": {
		"ruta": "res://Assets/Heroes/Aura/Secuencias_48x48/Aura Idle/spritesheet.png",
		"hframes": 10,
		"offset": Vector2(0, -18)
	},
	"move": {
		"ruta": "res://Assets/Heroes/Aura/Secuencias_48x48/Caminar/spritesheet.png",
		"hframes": 8,
		"offset": Vector2(0, -18)
	},
	"attack": {
		"ruta": "res://Assets/Heroes/Aura/Secuencias_48x48/Aura ataque/spritesheet.png",
		"hframes": 9,
		"offset": Vector2(0, -18)
	},
	"curar": {
		"ruta": "res://Assets/Heroes/Aura/Secuencias_48x48/Aura curacion/spritesheet.png",
		"hframes": 6,
		"offset": Vector2(0, -18)
	}
}

# --- PARÁMETROS CONFIGURABLES DE SOPORTE ---
@export_group("Habilidad de Curación")
@export var cantidad_curacion: float = 40.0
@export var duracion_area_curacion: float = 3.5

# Control de la segunda activable de Aura: Escudo de Resonancia Vital a aliados y a sí misma
var cooldown_escudo_aliados_restante: float = 0.0
const COOLDOWN_ESCUDO_ALIADOS_AURA: float = 14.0

# --- REFERENCIAS A NODOS ---
@onready var visual: Node2D = get_node_or_null("Visual")
@onready var sprite: Sprite2D = get_node_or_null("Visual/Sprite2D")
@onready var punto_baculo: Marker2D = get_node_or_null("Visual/PuntoBaculo")
@onready var animation_player: AnimationPlayer = get_node_or_null("AnimationPlayer")
@onready var rayo_visual: Line2D = get_node_or_null("RayoVisual")
@onready var rayo_nucleo: Line2D = get_node_or_null("RayoVisual/RayoNucleo")
@onready var sensor_enemigos: Area2D = get_node_or_null("SensorEnemigos")

# Efecto visual dinámico de curación en suelo 2.5D
var area_curacion_visual: Node2D = null
var particulas_curacion: CPUParticles2D = null
var circulo_halo_curacion: Node2D = null
var _tween_curacion: Tween = null
var _temporizador_pulsos_curacion: float = 0.0
var _tiempo_curacion_restante: float = 0.0
const RADIO_CURACION: float = 95.0

# --- VARIABLES DE CONTROL INTERNO ---
var texturas_cargadas: Dictionary = {}
var estado_actual_anim: String = ""
var atacando: bool = false
var ejecutando_cast_curar: bool = false
var destino_movimiento_pendiente: Vector2 = Vector2.ZERO
var tiene_movimiento_pendiente: bool = false
var _rayo_activo: bool = false
var dano_aplicado_en_este_ataque: bool = false
var objetivo_ataque_actual: Node2D = null
var ultima_posicion_objetivo_ataque: Vector2 = Vector2.ZERO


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

	# Nitidez Pixel Art
	if sprite != null:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if rayo_visual != null:
		rayo_visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rayo_visual.visible = false
	if rayo_nucleo != null:
		rayo_nucleo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_precargar_texturas()
	_crear_efecto_visual_curacion()

	# Escala base 1.5x para el contenedor visual
	if visual != null:
		visual.scale = Vector2(1.5, 1.5)

	if animation_player != null:
		animation_player.animation_finished.connect(_al_terminar_animacion)

	_cambiar_estado_sprite("idle")


func _physics_process(delta: float) -> void:
	if ejecutando_cast_curar:
		velocity = Vector2.ZERO
		esta_moviendose = false

	var esta_totalmente_inmovil: bool = (not esta_moviendose) or velocity.length_squared() < 4.0

	if _rayo_activo:
		_actualizar_geometria_rayo()

	if not esta_totalmente_inmovil and not ejecutando_cast_curar:
		# PRIORIDAD EXCLUSIVA: LOCOMOCIÓN
		# Si el jugador ordena moverse, la orden cancela inmediatamente el ataque en curso.
		# Se descuenta una breve penalización táctica (0.35s) para que no tarde mucho en volver a atacar.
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
		# ESTANDO TOTALMENTE INMÓVIL EN EL SUELO:
		if not atacando and not ejecutando_cast_curar:
			if enemigo_objetivo != null and is_instance_valid(enemigo_objetivo) and not enemigo_objetivo.is_queued_for_deletion():
				var dir_x: float = enemigo_objetivo.global_position.x - global_position.x
				if abs(dir_x) > 0.1:
					orientar_personaje(dir_x < 0.0)
			reproducir_idle()

	# Procesar pulsos de curación activa en el tiempo
	if _tiempo_curacion_restante > 0.0:
		_tiempo_curacion_restante -= delta
		_temporizador_pulsos_curacion -= delta
		if _temporizador_pulsos_curacion <= 0.0:
			_temporizador_pulsos_curacion = 0.5 # Pulso cada 0.5s
			_aplicar_pulso_curativo_en_area()

		# Pasiva 1 o Mejora: ralentiza a los enemigos que entren en el área
		if _tiene_mejora("pasiva_1") or _tiene_mejora("mejora_activable"):
			_aplicar_ralentizacion_enemigos_en_area()
		
		if _tiempo_curacion_restante <= 0.0:
			_tiempo_curacion_restante = 0.0
			if GestorGlobal != null and GestorGlobal.has_method("detener_sfx_aura_curacion"):
				GestorGlobal.detener_sfx_aura_curacion(true)
			if not atacando and not ejecutando_cast_curar:
				if esta_moviendose or not velocity.is_zero_approx():
					reproducir_caminata()
				else:
					reproducir_idle()

	# Cooldown de segunda activable (Escudo de Resonancia Vital a aliados)
	if cooldown_escudo_aliados_restante > 0.0:
		cooldown_escudo_aliados_restante -= delta
		if cooldown_escudo_aliados_restante < 0.0:
			cooldown_escudo_aliados_restante = 0.0

	super._physics_process(delta)


## Sobrescritura de la rutina de combate: sólo procesa temporizador y ataca estando inmóvil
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

	# Solo ataca si tiene un enemigo vivo dentro de su alcance a distancia (respetando extremidades colosales)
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


## Ejecución de ataque a distancia con báculo (Rayo Bio-energético)
func ejecutar_ataque_a_objetivo(objetivo: Node2D) -> bool:
	var esta_totalmente_inmovil: bool = (not esta_moviendose) or velocity.length_squared() < 4.0
	if not esta_totalmente_inmovil or not listo_para_atacar or atacando or ejecutando_cast_curar:
		return false

	if objetivo == null or not is_instance_valid(objetivo) or objetivo.is_queued_for_deletion():
		return false

	# Fijar y asegurar el objetivo para este ciclo de ataque completo
	objetivo_ataque_actual = objetivo
	ultima_posicion_objetivo_ataque = objetivo.global_position + Vector2(0, -12)

	# Orientar hacia el enemigo
	var dir_x: float = objetivo.global_position.x - global_position.x
	if abs(dir_x) > 0.1:
		orientar_personaje(dir_x < 0.0)

	atacando = true
	dano_aplicado_en_este_ataque = false
	_cambiar_estado_sprite("attack")

	# El rayo y el daño se sincronizan para salir cuando el báculo está atrás listo para disparar (frame 5, a los 0.5s)
	# y se mantiene visible hasta el final de la animación (0.9s), donde se oculta en _al_terminar_animacion.
	var temporizador_disparo_rayo = get_tree().create_timer(0.5)
	temporizador_disparo_rayo.timeout.connect(func():
		if atacando and not ejecutando_cast_curar:
			_disparar_rayo()
			if not dano_aplicado_en_este_ataque and objetivo_ataque_actual != null and is_instance_valid(objetivo_ataque_actual) and not objetivo_ataque_actual.is_queued_for_deletion():
				if objetivo_ataque_actual.has_method("recibir_dano"):
					objetivo_ataque_actual.recibir_dano(poder_ataque, self)
					dano_aplicado_en_este_ataque = true
					aplicar_robo_de_vida(poder_ataque)
					ataque_ejecutado.emit(poder_ataque, global_position)

					# Pasiva 2 "Catálisis Acelerada":
					# Probabilidad reducida (20%, desbloqueable con 2 pts) de aplicar Vulnerabilidad Enzimática:
					if _tiene_mejora("pasiva_2") and randf() < 0.20:
						if objetivo_ataque_actual != null and is_instance_valid(objetivo_ataque_actual) and not objetivo_ataque_actual.is_queued_for_deletion() and objetivo_ataque_actual.has_method("aplicar_vulnerabilidad_enzimatica"):
							objetivo_ataque_actual.aplicar_vulnerabilidad_enzimatica(4.0)
							print("[Aura] ¡Pasiva 2 activada! Vulnerabilidad enzimática aplicada al blanco.")

					# Efecto Legendario Rango: Rayo Conductor de Plasma Encadenado (Colimador Cuántico de ADN)
					if bono_rayo_plasma > 0.0:
						var tirada_plasma: float = randf() * 100.0
						if tirada_plasma <= bono_rayo_plasma:
							if objetivo_ataque_actual != null and is_instance_valid(objetivo_ataque_actual) and not objetivo_ataque_actual.is_queued_for_deletion():
								_encadenar_rayo_plasma_desde(objetivo_ataque_actual)
	)

	# Se consume el tiempo de cadencia/enfriamiento del ataque
	temporizador_ataque = tiempo_entre_ataques
	listo_para_atacar = false
	return true


# ==============================================================================
# HABILIDAD ACTIVA: AURA REGENERATIVA (CURACIÓN COLECTIVA)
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


## Activación de la segunda habilidad activable e independiente: Escudo de Resonancia Vital
func activar_segunda_habilidad() -> bool:
	if acciones_desactivadas or modo_marcha_victoria or vida_actual <= 0.0:
		return false

	# Requiere tener desbloqueada la segunda activable (3 pts):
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
	# Si estaba atacando, cancelamos el ataque y aseguramos limpiar el rayo
	if atacando:
		atacando = false
		objetivo_ataque_actual = null
		ultima_posicion_objetivo_ataque = Vector2.ZERO
		temporizador_ataque = minf(tiempo_entre_ataques, 0.4)

	_ocultar_rayo()

	# Si estaba caminando, guardamos su destino para reanudar la trayectoria al terminar la animación
	if esta_moviendose or not velocity.is_zero_approx():
		tiene_movimiento_pendiente = true
		destino_movimiento_pendiente = posicion_objetivo
		esta_moviendose = false
		velocity = Vector2.ZERO
	else:
		tiene_movimiento_pendiente = false

	ejecutando_cast_curar = true
	tiempo_recarga_actual = tiempo_recarga_habilidad
	_ocultar_rayo()
	_cambiar_estado_sprite("curar")

	# Inicia el área que cura poco a poco a lo largo de duracion_area_curacion (3.5s)
	_tiempo_curacion_restante = duracion_area_curacion
	_temporizador_pulsos_curacion = 0.0 # Primer pulso inmediato
	_aplicar_pulso_curativo_en_area()

	_disparar_efecto_visual_curacion()
	if GestorGlobal != null and GestorGlobal.has_method("iniciar_sfx_aura_curacion"):
		GestorGlobal.iniciar_sfx_aura_curacion()


## Segunda activable: otorga Escudo de Resonancia Vital a todos los aliados y a la propia Aura
func ejecutar_escudo_resonancia_aliados() -> void:
	cooldown_escudo_aliados_restante = COOLDOWN_ESCUDO_ALIADOS_AURA
	print("[Aura] ¡SEGUNDA ACTIVABLE ACTIVADA! Escudo de Resonancia Vital desplegado a aliados y Aura.")

	# Animación de casteo breve de bendición
	if not atacando:
		_cambiar_estado_sprite("curar")
		get_tree().create_timer(0.5).timeout.connect(func():
			if not atacando:
				reproducir_idle()
		)

	var gestor = get_node_or_null("/root/GestorGlobal")
	var tiene_resonancia_cadena: bool = (gestor != null and gestor.has_method("tiene_mejora_perk") and gestor.tiene_mejora_perk("resonancia_pulso_curativo"))
	if tiene_resonancia_cadena:
		if gestor != null and gestor.has_method("reproducir_sfx_aura_resonancia_cadena"):
			gestor.reproducir_sfx_aura_resonancia_cadena()
	else:
		if gestor != null and gestor.has_method("reproducir_sfx_aura_escudo"):
			gestor.reproducir_sfx_aura_escudo()

	var aliados: Array[Node] = get_tree().get_nodes_in_group("heroes")
	for aliado in aliados:
		if aliado is CharacterBody2D and is_instance_valid(aliado) and not aliado.is_queued_for_deletion():
			if aliado.has_method("aplicar_resonancia_vital"):
				aliado.aplicar_resonancia_vital(5.0, 0.20)

			# Perk Mayor Mundo 3: Resonancia de Pulso Curativo en Cadena (Curación instantánea + Inmunidad a inmovilización)
			if tiene_resonancia_cadena:
				if aliado.has_method("curar_vida") and "vida_maxima" in aliado:
					aliado.curar_vida(aliado.vida_maxima * 0.25)
				if aliado.has_method("otorgar_inmunidad_inmovilizacion"):
					aliado.otorgar_inmunidad_inmovilizacion(6.0)
			
			var escena_raiz = get_tree().current_scene
			if escena_raiz != null:
				var script_num = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
				if script_num != null and script_num.has_method("crear_texto"):
					var msg: String = "¡RESONANCIA EN CADENA!" if tiene_resonancia_cadena else "¡ESCUDO RESONANCIA!"
					var col: Color = Color(0.2, 1.5, 0.6) if tiene_resonancia_cadena else Color(0.3, 1.4, 0.9)
					script_num.crear_texto(escena_raiz, aliado.global_position + Vector2(0.0, -32.0), msg, col, 12)


## Obtiene el radio efectivo de curación (Pasiva 1 amplía el área un 150%, radio 2.5x)
func _obtener_radio_curacion_efectivo() -> float:
	var tiene_pasiva_ampliada: bool = _tiene_mejora("pasiva_1")
	return RADIO_CURACION * (2.5 if tiene_pasiva_ampliada else 1.0)


## Aplica curación a todos los héroes (incluyendo a Aura) que estén dentro del radio del área
func _aplicar_pulso_curativo_en_area() -> void:
	var curacion_por_pulso: float = cantidad_curacion / (duracion_area_curacion / 0.5)
	var radio_efectivo: float = _obtener_radio_curacion_efectivo()
	var aliados: Array[Node] = get_tree().get_nodes_in_group("heroes")
	for aliado in aliados:
		if aliado is CharacterBody2D and is_instance_valid(aliado) and not aliado.is_queued_for_deletion():
			# Verificamos si está dentro del área de regeneración creada bajo Aura
			var dist: float = global_position.distance_to(aliado.global_position)
			if dist <= radio_efectivo:
				if aliado.has_method("curar_vida"):
					aliado.curar_vida(curacion_por_pulso)
				elif "vida_actual" in aliado and "vida_maxima" in aliado:
					aliado.vida_actual = minf(aliado.vida_maxima, aliado.vida_actual + curacion_por_pulso)
					if aliado.has_method("actualizar_interfaz_visual"):
						aliado.actualizar_interfaz_visual()


## Mejora de habilidad: Ralentiza a todos los patógenos dentro del área de curación
func _aplicar_ralentizacion_enemigos_en_area() -> void:
	var radio_efectivo: float = _obtener_radio_curacion_efectivo()
	var enemigos: Array[Node] = get_tree().get_nodes_in_group("enemigos")
	for enemigo in enemigos:
		if enemigo is CharacterBody2D and is_instance_valid(enemigo) and not enemigo.is_queued_for_deletion():
			var dist: float = global_position.distance_to(enemigo.global_position)
			if dist <= radio_efectivo:
				if enemigo.has_method("aplicar_ralentizacion"):
					# Ralentiza un 45% (factor 0.55) durante 1.2s continuo
					enemigo.aplicar_ralentizacion(0.55, 1.2)


func _crear_efecto_visual_curacion() -> void:
	area_curacion_visual = Node2D.new()
	area_curacion_visual.name = "AreaCuracionVisual"
	area_curacion_visual.position = Vector2(0, 1.0)
	# z_index = 0 con show_behind_parent = true asegura que el halo y las partículas
	# se rendericen por encima del fondo arterial (Sprite2D z_index=0) pero detrás del sprite de Aura.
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
	# Las partículas de sanación suben hacia arriba por lo que se renderizan en z_index = 1
	# para ser visibles tanto alrededor como elevándose sobre el personaje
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
	# Disco base translúcido amplio de curación sobre el suelo (Radio duplicado de 46 a 92 px)
	circulo_halo_curacion.draw_circle(Vector2.ZERO, 92.0, Color(0.12, 0.85, 0.35, 0.28))
	circulo_halo_curacion.draw_arc(Vector2.ZERO, 92.0, 0, TAU, 48, Color(0.4, 1.45, 0.65, 0.95), 2.8)
	circulo_halo_curacion.draw_arc(Vector2.ZERO, 64.0, 0, TAU, 36, Color(0.65, 1.55, 0.8, 0.85), 2.0)
	circulo_halo_curacion.draw_arc(Vector2.ZERO, 36.0, 0, TAU, 28, Color(0.85, 1.65, 0.95, 0.75), 1.5)


func _disparar_efecto_visual_curacion() -> void:
	if not area_curacion_visual:
		return
	if _tween_curacion and _tween_curacion.is_valid():
		_tween_curacion.kill()

	area_curacion_visual.visible = true
	area_curacion_visual.scale = Vector2(0.3, 0.3)
	area_curacion_visual.modulate = Color(1, 1, 1, 0.0)

	if particulas_curacion:
		particulas_curacion.emitting = true

	_tween_curacion = create_tween()
	_tween_curacion.set_parallel(true)
	var tiene_pasiva_ampliada: bool = _tiene_mejora("pasiva_1")
	var escala_final: Vector2 = Vector2(2.5, 2.5) if tiene_pasiva_ampliada else Vector2(1.0, 1.0)
	_tween_curacion.tween_property(area_curacion_visual, "scale", escala_final, 0.35)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_curacion.tween_property(area_curacion_visual, "modulate:a", 1.0, 0.25)

	# Mantener activo durante la duración y luego desvanecer
	_tween_curacion.chain().tween_interval(duracion_area_curacion)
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
	if estado_actual_anim == "attack" and sprite:
		var frm: int = clampi(sprite.frame, 0, PUNTAS_BACULO_ATAQUE.size() - 1)
		var p_local = PUNTAS_BACULO_ATAQUE[frm]
		return Vector2(p_local.x * flip_x, p_local.y)
	if punto_baculo:
		return punto_baculo.position * Vector2(flip_x, 1.0)
	return Vector2(16.0 * flip_x, -26.0)

func _obtener_destino_rayo_local() -> Vector2:
	if objetivo_ataque_actual and is_instance_valid(objetivo_ataque_actual) and not objetivo_ataque_actual.is_queued_for_deletion():
		ultima_posicion_objetivo_ataque = objetivo_ataque_actual.global_position + Vector2(0, -12)
		return to_local(ultima_posicion_objetivo_ataque)

	# Si el objetivo murió mientras ya lo estaba atacando, mantiene el rayo hacia su última posición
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


## Encadena un rayo de plasma a otro enemigo cercano (Efecto Colimador Cuántico)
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

		var escena_raiz = get_tree().current_scene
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

			var script_num = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
			if script_num != null and script_num.has_method("crear_texto"):
				script_num.crear_texto(escena_raiz, pos_destino + Vector2(0.0, -22.0), "⚡ RAYO PLASMA", Color(0.4, 2.0, 2.5), 11)

			var script_impacto = load("res://scripts/Efectos/EfectoImpacto.gd")
			if script_impacto != null and script_impacto.has_method("crear_impacto"):
				script_impacto.crear_impacto(escena_raiz, pos_destino, Color(0.4, 1.8, 2.5), 10)

			var tw = linea_plasma.create_tween()
			tw.tween_property(linea_plasma, "modulate:a", 0.0, 0.22)
			tw.tween_callback(linea_plasma.queue_free)


# ==============================================================================
# GESTIÓN DE ANIMACIONES Y SPRITESHEETS
# ==============================================================================
## Orden de movimiento táctico:
## Si Aura está en mitad de su ataque y recibe una orden de marcha, se cancela el ataque de inmediato,
## se oculta el rayo y se consume el tiempo de cadencia (temporizador_ataque) para que cuente como acción.
func ordenar_movimiento_a(nuevo_destino: Vector2) -> void:
	if ejecutando_cast_curar:
		# Durante la animación de alzar el báculo, actualizamos el destino pendiente
		# para que marche hacia allí apenas termine la animación sin interrumpir el casteo.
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
	if animation_player == null or atacando:
		return
	if animation_player.current_animation != "idle":
		_cambiar_estado_sprite("idle")

func reproducir_caminata() -> void:
	if animation_player == null:
		return
	if animation_player.current_animation != "move":
		_cambiar_estado_sprite("move")

func _exit_tree() -> void:
	# Si Aura sale del árbol o muere, cancelamos inmediatamente cualquier escudo de emergencia
	# que haya proyectado sobre sus aliados y apagamos sus efectos
	_cancelar_escudos_emergencia_en_aliados()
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
	if estado_actual_anim == nuevo_estado and animation_player != null and animation_player.is_playing():
		return

	estado_actual_anim = nuevo_estado

	if sprite != null and TEXTURAS.has(nuevo_estado):
		var datos = TEXTURAS[nuevo_estado]
		if texturas_cargadas.has(nuevo_estado):
			sprite.texture = texturas_cargadas[nuevo_estado]
		else:
			sprite.texture = load(datos["ruta"])
		sprite.hframes = datos["hframes"]
		sprite.vframes = 1
		sprite.offset = datos.get("offset", Vector2(0, -18))
		sprite.frame = 0

	if animation_player != null and animation_player.has_animation(nuevo_estado):
		animation_player.play(nuevo_estado)

func _al_terminar_animacion(nombre_anim: StringName) -> void:
	if nombre_anim == &"attack":
		_ocultar_rayo()
		atacando = false
		objetivo_ataque_actual = null
		ultima_posicion_objetivo_ataque = Vector2.ZERO
		if esta_moviendose or not velocity.is_zero_approx():
			reproducir_caminata()
		else:
			reproducir_idle()
	elif nombre_anim == &"curar":
		ejecutando_cast_curar = false
		# Si tenía una orden de marcha antes o durante el casteo, reanuda su trayectoria al destino
		if tiene_movimiento_pendiente:
			tiene_movimiento_pendiente = false
			super.ordenar_movimiento_a(destino_movimiento_pendiente)
			reproducir_caminata()
		elif esta_moviendose or not velocity.is_zero_approx():
			reproducir_caminata()
		else:
			reproducir_idle()

func orientar_personaje(mirar_izquierda: bool) -> void:
	var signo: float = -1.5 if mirar_izquierda else 1.5
	if visual != null:
		visual.scale.x = signo
		visual.scale.y = 1.5

func _precargar_texturas() -> void:
	for nombre in TEXTURAS:
		var ruta: String = TEXTURAS[nombre]["ruta"]
		if ResourceLoader.exists(ruta):
			texturas_cargadas[nombre] = load(ruta)


## Consulta al GestorGlobal si Aura tiene una habilidad o pasiva desbloqueada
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
