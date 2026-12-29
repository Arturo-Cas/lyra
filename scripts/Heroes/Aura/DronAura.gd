# ==============================================================================
# DRON DE AURA: DronAura.gd
# ==============================================================================
# Qué hace: Sobrevuela de forma autónoma el campo de batalla brindando curación progresiva
#           y ataques láser morados posicionándose encima de sus objetivos.
# Para qué sirve: Recompensa de Nivel 6 (Inicio del Mundo 2: Barrera Hematoencefálica).
# Cómo funciona:
# 1. PATRULLANDO: Recorre puntos del mapa alrededor del escuadrón mientras sus acciones recargan.
# 2. VOLANDO_A_CURAR -> CURANDO: Vuela sobre el héroe más herido, se mantiene encima de él
#    y deja caer partículas verdes curativas aplicándole 4 pulsos suaves de curación.
# 3. VOLANDO_A_ATACAR -> ATACANDO: Vuela sobre un enemigo y dispara una ráfaga de 3 rayos láser morados.
# ==============================================================================
extends Node2D

enum EstadoDron {
	PATRULLANDO,
	VOLANDO_A_CURAR,
	CURANDO,
	VOLANDO_A_ATACAR,
	ATACANDO
}

const INTERVALO_CURACION: float = 2.4
const INTERVALO_DISPARO: float = 0.85
const RANGO_DETECCION_ENEMIGO: float = 950.0
const DANO_RAYO_MORADO: float = 16.0
const PORCENTAJE_CURACION_TOTAL: float = 0.20
const PULSOS_CURACION: int = 4
const INTERVALO_PULSO_CURACION: float = 0.45
const DISPAROS_POR_RAFAGA: int = 3
const INTERVALO_ENTRE_DISPAROS_RAFAGA: float = 0.28
const VELOCIDAD_VUELO_DRON: float = 280.0
const VELOCIDAD_PATRULLA_DRON: float = 135.0
const ALTURA_SOBRE_OBJETIVO: float = -54.0

@onready var sprite: Sprite2D = $SpriteDron
@onready var rayo_laser: Line2D = $RayoLaser
@onready var rayo_curacion: Line2D = $RayoCuracion
@onready var particulas_propulsion: CPUParticles2D = $ParticulasPropulsion

var estado_actual: EstadoDron = EstadoDron.PATRULLANDO
var temporizador_curacion: float = 1.0
var temporizador_disparo: float = 0.6

var heroe_objetivo_actual: Node2D = null
var enemigo_objetivo_actual: Node2D = null

# Control de pulsos de curación progresiva y ráfaga de 3 disparos
var pulsos_curacion_restantes: int = 0
var temporizador_pulso_cura: float = 0.0
var disparos_restantes_rafaga: int = 0
var temporizador_rafaga: float = 0.0

# Patrulla por el mapa
var punto_patrulla_actual: Vector2 = Vector2.ZERO
var temporizador_cambio_patrulla: float = 0.0
var particulas_curacion_dron: CPUParticles2D = null
var rayo_laser_nucleo: Line2D = null
var tiempo_acumulado: float = 0.0
var tiempo_animacion_accion: float = 0.0


func _ready() -> void:
	add_to_group("aliados")
	z_index = 15
	if rayo_laser != null:
		rayo_laser.visible = false
		rayo_laser.width = 11.0
		rayo_laser.default_color = Color(0.2, 1.55, 1.05, 0.95)
		rayo_laser.begin_cap_mode = Line2D.LINE_CAP_ROUND
		rayo_laser.end_cap_mode = Line2D.LINE_CAP_ROUND

		# Qué hace: Crea un núcleo luminoso interno dentro del rayo de ataque del dron.
		# Para qué sirve: Replicar el brillo verde-menta del núcleo del dron y hacer el rayo mucho más visible.
		# Cómo funciona: Añade un Line2D hijo más delgado y brillante que sigue exactamente los puntos de rayo_laser.
		rayo_laser_nucleo = Line2D.new()
		rayo_laser_nucleo.name = "RayoLaserNucleo"
		rayo_laser_nucleo.width = 4.5
		rayo_laser_nucleo.default_color = Color(0.75, 1.9, 1.45, 1.0)
		rayo_laser_nucleo.begin_cap_mode = Line2D.LINE_CAP_ROUND
		rayo_laser_nucleo.end_cap_mode = Line2D.LINE_CAP_ROUND
		rayo_laser.add_child(rayo_laser_nucleo)
	if rayo_curacion != null:
		rayo_curacion.visible = false
	_inicializar_particulas_curacion()
	_elegir_nuevo_punto_patrulla()


## Qué hace: Crea el emisor de partículas verdes que caen desde el dron al curar a un héroe.
## Para qué sirve: Dar retroalimentación visual clara de la curación progresiva sobre el aliado.
## Cómo funciona: Instancia un CPUParticles2D hijo dirigido hacia abajo con gravedad y degradado verde.
func _inicializar_particulas_curacion() -> void:
	particulas_curacion_dron = CPUParticles2D.new()
	particulas_curacion_dron.name = "ParticulasCuracionDron"
	particulas_curacion_dron.position = Vector2(0.0, 12.0)
	particulas_curacion_dron.emitting = false
	particulas_curacion_dron.one_shot = false
	particulas_curacion_dron.amount = 20
	particulas_curacion_dron.lifetime = 0.65
	particulas_curacion_dron.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particulas_curacion_dron.emission_rect_extents = Vector2(10.0, 4.0)
	particulas_curacion_dron.direction = Vector2(0.0, 1.0)
	particulas_curacion_dron.spread = 32.0
	particulas_curacion_dron.gravity = Vector2(0.0, 95.0)
	particulas_curacion_dron.initial_velocity_min = 18.0
	particulas_curacion_dron.initial_velocity_max = 38.0
	particulas_curacion_dron.scale_amount_min = 2.0
	particulas_curacion_dron.scale_amount_max = 3.6

	var grad := Gradient.new()
	grad.set_color(0, Color(0.35, 1.5, 0.6, 0.95))
	grad.add_point(0.6, Color(0.25, 1.25, 0.45, 0.85))
	grad.set_color(1, Color(0.15, 0.9, 0.3, 0.0))
	particulas_curacion_dron.color_ramp = grad
	add_child(particulas_curacion_dron)


func _physics_process(delta: float) -> void:
	tiempo_acumulado += delta

	# Qué hace: Controla la animación por cuadros del nuevo dron según su estado actual.
	# Para qué sirve: Reproducir la animación de 9 cuadros únicamente al atacar o curar, y mantenerlo
	#                 sin animación (frame 0) mientras sobrevuela patrullando o desplazándose.
	# Cómo funciona: Si estado_actual es ATACANDO o CURANDO avanza tiempo_animacion_accion a 12 fps;
	#                 en cualquier otro estado fija sprite.frame = 0.
	if sprite != null:
		if (estado_actual == EstadoDron.ATACANDO or estado_actual == EstadoDron.CURANDO) and sprite.hframes > 1:
			tiempo_animacion_accion += delta
			sprite.frame = int(tiempo_animacion_accion * 12.0) % sprite.hframes
		else:
			tiempo_animacion_accion = 0.0
			sprite.frame = 0

	if temporizador_curacion > 0.0 and estado_actual != EstadoDron.CURANDO:
		temporizador_curacion -= delta
	if temporizador_disparo > 0.0 and estado_actual != EstadoDron.ATACANDO:
		temporizador_disparo -= delta

	match estado_actual:
		EstadoDron.PATRULLANDO:
			_procesar_patrulla(delta)
		EstadoDron.VOLANDO_A_CURAR:
			_procesar_vuelo_hacia_curacion(delta)
		EstadoDron.CURANDO:
			_procesar_curacion_progresiva(delta)
		EstadoDron.VOLANDO_A_ATACAR:
			_procesar_vuelo_hacia_ataque(delta)
		EstadoDron.ATACANDO:
			_procesar_rafaga_ataque(delta)


## Qué hace: Mueve el dron patrullando suavemente mientras espera que recarguen cura o ataque.
## Para qué sirve: Mantener al dron activo recorriendo el campo cuando no ejecuta una acción.
## Cómo funciona: Si la curación o el ataque están listos, cambia de estado hacia el objetivo; si no, patrulla.
func _procesar_patrulla(delta: float) -> void:
	if particulas_curacion_dron != null:
		particulas_curacion_dron.emitting = false

	# Prioridad 1: Curar al héroe más herido si el enfriamiento terminó
	if temporizador_curacion <= 0.0:
		var candidato_heroe := _buscar_heroe_mas_herido()
		if candidato_heroe != null:
			heroe_objetivo_actual = candidato_heroe
			estado_actual = EstadoDron.VOLANDO_A_CURAR
			return
		temporizador_curacion = 0.8

	# Prioridad 2: Volar sobre un enemigo para atacarlo si el disparo está listo
	if temporizador_disparo <= 0.0:
		var candidato_enemigo := _buscar_enemigo_cercano()
		if candidato_enemigo != null:
			enemigo_objetivo_actual = candidato_enemigo
			estado_actual = EstadoDron.VOLANDO_A_ATACAR
			return
		temporizador_disparo = 0.6

	# Patrulla fluida por el mapa
	temporizador_cambio_patrulla -= delta
	if temporizador_cambio_patrulla <= 0.0 or global_position.distance_to(punto_patrulla_actual) <= 18.0:
		_elegir_nuevo_punto_patrulla()

	_mover_hacia_punto(punto_patrulla_actual, VELOCIDAD_PATRULLA_DRON, delta)


## Vuela hasta posicionarse justo encima del héroe objetivo para comenzar a curarlo
func _procesar_vuelo_hacia_curacion(delta: float) -> void:
	if not _es_objetivo_vivo(heroe_objetivo_actual):
		heroe_objetivo_actual = null
		estado_actual = EstadoDron.PATRULLANDO
		return

	var pos_sobre_heroe: Vector2 = heroe_objetivo_actual.global_position + Vector2(0.0, ALTURA_SOBRE_OBJETIVO)
	_mover_hacia_punto(pos_sobre_heroe, VELOCIDAD_VUELO_DRON, delta)

	if global_position.distance_to(pos_sobre_heroe) <= 16.0:
		estado_actual = EstadoDron.CURANDO
		pulsos_curacion_restantes = PULSOS_CURACION
		temporizador_pulso_cura = 0.0
		if particulas_curacion_dron != null:
			particulas_curacion_dron.emitting = true
		if GestorGlobal != null and GestorGlobal.has_method("iniciar_sfx_dron_cura"):
			GestorGlobal.iniciar_sfx_dron_cura()


## Permanece encima del héroe aplicándole pulsos pequeños de curación progresiva
func _procesar_curacion_progresiva(delta: float) -> void:
	if not _es_objetivo_vivo(heroe_objetivo_actual):
		_finalizar_curacion()
		return

	# Acompañar al héroe desde arriba mientras lo cura
	var bobbing: float = sin(tiempo_acumulado * 4.0) * 3.0
	var pos_sobre_heroe: Vector2 = heroe_objetivo_actual.global_position + Vector2(0.0, ALTURA_SOBRE_OBJETIVO + bobbing)
	_mover_hacia_punto(pos_sobre_heroe, VELOCIDAD_VUELO_DRON, delta)

	temporizador_pulso_cura -= delta
	if temporizador_pulso_cura <= 0.0:
		if pulsos_curacion_restantes > 0:
			_aplicar_pulso_curacion(heroe_objetivo_actual)
			pulsos_curacion_restantes -= 1
			temporizador_pulso_cura = INTERVALO_PULSO_CURACION
		else:
			_finalizar_curacion()


func _finalizar_curacion() -> void:
	if particulas_curacion_dron != null:
		particulas_curacion_dron.emitting = false
	if rayo_curacion != null:
		rayo_curacion.visible = false
	if GestorGlobal != null and GestorGlobal.has_method("detener_sfx_dron_cura"):
		GestorGlobal.detener_sfx_dron_cura(true)
	heroe_objetivo_actual = null
	temporizador_curacion = INTERVALO_CURACION
	temporizador_disparo = maxf(temporizador_disparo, 0.6)
	estado_actual = EstadoDron.PATRULLANDO


## Vuela hasta posicionarse encima del enemigo objetivo antes de disparar los 3 láseres
func _procesar_vuelo_hacia_ataque(delta: float) -> void:
	if not _es_objetivo_vivo(enemigo_objetivo_actual):
		enemigo_objetivo_actual = _buscar_enemigo_cercano()
		if enemigo_objetivo_actual == null:
			estado_actual = EstadoDron.PATRULLANDO
			return

	var pos_sobre_enemigo: Vector2 = enemigo_objetivo_actual.global_position + Vector2(0.0, ALTURA_SOBRE_OBJETIVO)
	_mover_hacia_punto(pos_sobre_enemigo, VELOCIDAD_VUELO_DRON, delta)

	if global_position.distance_to(pos_sobre_enemigo) <= 18.0:
		estado_actual = EstadoDron.ATACANDO
		disparos_restantes_rafaga = DISPAROS_POR_RAFAGA
		temporizador_rafaga = 0.0


## Permanece encima del enemigo y dispara 3 ataques láser morados antes de volver a patrullar
func _procesar_rafaga_ataque(delta: float) -> void:
	if not _es_objetivo_vivo(enemigo_objetivo_actual):
		enemigo_objetivo_actual = _buscar_enemigo_cercano()
		if enemigo_objetivo_actual == null:
			_finalizar_ataque()
			return

	var pos_sobre_enemigo: Vector2 = enemigo_objetivo_actual.global_position + Vector2(0.0, ALTURA_SOBRE_OBJETIVO)
	_mover_hacia_punto(pos_sobre_enemigo, VELOCIDAD_VUELO_DRON, delta)

	temporizador_rafaga -= delta
	if temporizador_rafaga <= 0.0:
		if disparos_restantes_rafaga > 0:
			_ejecutar_disparo_laser_morado(enemigo_objetivo_actual)
			disparos_restantes_rafaga -= 1
			temporizador_rafaga = INTERVALO_ENTRE_DISPAROS_RAFAGA
		else:
			_finalizar_ataque()


func _finalizar_ataque() -> void:
	enemigo_objetivo_actual = null
	temporizador_disparo = INTERVALO_DISPARO
	estado_actual = EstadoDron.PATRULLANDO


## Desplaza suavemente el dron hacia un punto con balanceo orgánico y orienta el sprite
func _mover_hacia_punto(destino: Vector2, velocidad: float, delta: float) -> void:
	var dir_x: float = destino.x - global_position.x
	if sprite != null and absf(dir_x) > 8.0:
		sprite.scale.x = 1.0 if dir_x >= 0.0 else -1.0

	var nueva_pos: Vector2 = global_position.move_toward(destino, velocidad * delta)
	nueva_pos.y += sin(tiempo_acumulado * 3.5) * 0.25
	global_position = nueva_pos


func _elegir_nuevo_punto_patrulla() -> void:
	temporizador_cambio_patrulla = randf_range(2.0, 3.2)
	var _arbol_grp_296_1 := get_tree()
	var heroes: Array[Node] = []
	if _arbol_grp_296_1 != null:
		heroes = _arbol_grp_296_1.get_nodes_in_group("heroes")
	var suma_pos: Vector2 = Vector2.ZERO
	var conteo: int = 0
	for h in heroes:
		if _es_objetivo_vivo(h as Node2D):
			suma_pos += (h as Node2D).global_position
			conteo += 1

	var centro_referencia: Vector2 = (suma_pos / float(conteo)) if conteo > 0 else global_position
	var offset_x: float = randf_range(-240.0, 240.0)
	var offset_y: float = randf_range(-110.0, 40.0)
	punto_patrulla_actual = Vector2(
		clampf(centro_referencia.x + offset_x, 120.0, 1030.0),
		clampf(centro_referencia.y + offset_y, 260.0, 560.0)
	)


func _es_objetivo_vivo(nodo) -> bool:
	if nodo == null or not is_instance_valid(nodo):
		return false
	if not (nodo is Node2D) or nodo.is_queued_for_deletion():
		return false
	if "vida_actual" in nodo and nodo.vida_actual <= 0.0:
		return false
	return true


## Encuentra al héroe vivo con menor porcentaje de salud
func _buscar_heroe_mas_herido() -> Node2D:
	var _arbol_grp_325_2 := get_tree()
	var heroes: Array[Node] = []
	if _arbol_grp_325_2 != null:
		heroes = _arbol_grp_325_2.get_nodes_in_group("heroes")
	var peor_heroe: Node2D = null
	var menor_porcentaje: float = 0.96

	for h in heroes:
		if h is CharacterBody2D and _es_objetivo_vivo(h):
			if "vida_actual" in h and "vida_maxima" in h:
				var pct: float = h.vida_actual / maxf(1.0, h.vida_maxima)
				if pct < menor_porcentaje:
					menor_porcentaje = pct
					peor_heroe = h

	return peor_heroe


## Aplica un pulso pequeño de curación progresiva al héroe debajo del dron
func _aplicar_pulso_curacion(heroe: Node2D) -> void:
	var cantidad_por_pulso: float = 9.0
	if "vida_maxima" in heroe:
		cantidad_por_pulso = maxf(3.0, (heroe.vida_maxima * PORCENTAJE_CURACION_TOTAL) / float(PULSOS_CURACION))

	if heroe.has_method("curar_vida"):
		heroe.curar_vida(cantidad_por_pulso)
	elif "vida_actual" in heroe and "vida_maxima" in heroe:
		heroe.vida_actual = minf(heroe.vida_maxima, heroe.vida_actual + cantidad_por_pulso)
		if heroe.has_method("actualizar_interfaz_visual"):
			heroe.actualizar_interfaz_visual()

	# Pequeño destello de haz curativo descendente hacia el héroe
	if rayo_curacion != null:
		rayo_curacion.clear_points()
		rayo_curacion.add_point(Vector2(0.0, 10.0))
		rayo_curacion.add_point(to_local(heroe.global_position + Vector2(0.0, -14.0)))
		rayo_curacion.visible = true
		rayo_curacion.modulate.a = 0.75
		var tw := create_tween()
		tw.tween_property(rayo_curacion, "modulate:a", 0.0, 0.25)
		tw.finished.connect(func():
			if rayo_curacion != null:
				rayo_curacion.visible = false
				rayo_curacion.modulate.a = 1.0
		)

	var arbol_raiz: SceneTree = get_tree()
	var escena_raiz = arbol_raiz.current_scene if arbol_raiz != null else null
	if escena_raiz != null:
		var script_num = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
		if script_num != null and script_num.has_method("crear_texto"):
			script_num.crear_texto(escena_raiz, heroe.global_position + Vector2(randf_range(-10.0, 10.0), -28.0), "+%d" % int(roundf(cantidad_por_pulso)), Color(0.25, 1.4, 0.55), 11)


## Busca el enemigo vivo más cercano dentro del rango
func _buscar_enemigo_cercano() -> Node2D:
	var _arbol_grp_378_3 := get_tree()
	var enemigos: Array[Node] = []
	if _arbol_grp_378_3 != null:
		enemigos = _arbol_grp_378_3.get_nodes_in_group("enemigos")
	var mejor_enemigo: Node2D = null
	var menor_dist: float = RANGO_DETECCION_ENEMIGO

	for e in enemigos:
		if e is CharacterBody2D and _es_objetivo_vivo(e):
			var dist: float = global_position.distance_to(e.global_position)
			if dist < menor_dist:
				menor_dist = dist
				mejor_enemigo = e

	return mejor_enemigo


## Dispara un rayo láser morado rápido hacia el enemigo debajo del dron
func _ejecutar_disparo_laser_morado(enemigo: Node2D) -> void:
	if rayo_laser != null:
		var p_origen := Vector2(0.0, 8.0)
		var p_destino := to_local(enemigo.global_position + Vector2(0.0, -12.0))
		rayo_laser.clear_points()
		rayo_laser.add_point(p_origen)
		rayo_laser.add_point(p_destino)
		if rayo_laser_nucleo != null:
			rayo_laser_nucleo.clear_points()
			rayo_laser_nucleo.add_point(p_origen)
			rayo_laser_nucleo.add_point(p_destino)
		rayo_laser.visible = true
		rayo_laser.modulate.a = 1.0

		var tw := create_tween()
		tw.tween_property(rayo_laser, "modulate:a", 0.0, 0.26)
		tw.finished.connect(func():
			if rayo_laser != null:
				rayo_laser.visible = false
				rayo_laser.modulate.a = 1.0
		)

	if enemigo.has_method("recibir_dano"):
		enemigo.recibir_dano(DANO_RAYO_MORADO, self)

	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_aura_dron"):
		GestorGlobal.reproducir_sfx_aura_dron()

	_generar_destello_impacto(enemigo.global_position + Vector2(0.0, -12.0))


## Destello visual morado en el punto de impacto del láser
func _generar_destello_impacto(pos: Vector2) -> void:
	var arbol_raiz: SceneTree = get_tree()
	var escena_raiz = arbol_raiz.current_scene if arbol_raiz != null else null
	if escena_raiz == null:
		return

	var destello = Line2D.new()
	destello.width = 4.0
	destello.default_color = Color(0.25, 1.65, 1.15, 1.0)
	destello.points = PackedVector2Array([Vector2(-6, 0), Vector2(6, 0), Vector2(0, -6), Vector2(0, 6)])
	destello.global_position = pos
	escena_raiz.add_child(destello)

	var tw := destello.create_tween()
	tw.set_parallel(true)
	tw.tween_property(destello, "scale", Vector2(1.8, 1.8), 0.15)
	tw.tween_property(destello, "modulate:a", 0.0, 0.15)
	tw.finished.connect(func():
		if is_instance_valid(destello):
			destello.queue_free()
	)


func _exit_tree() -> void:
	if GestorGlobal != null and GestorGlobal.has_method("detener_sfx_dron_cura"):
		GestorGlobal.detener_sfx_dron_cura(false)
