# ==============================================================================
# DRON DE AURA: DronAura.gd
# ==============================================================================
# Qué hace: Sobrevuela al grupo de héroes brindando asistencia médica y ofensiva.
# Para qué sirve: Recompensa de Nivel 6 (Inicio del Mundo 2: Barrera Hematoencefálica).
# Comportamiento:
# 1. Flota y sobrevuela suavemente sobre el centroide del escuadrón de héroes.
# 2. Periódicamente (cada 3.5s) busca al héroe más herido y le dispara un haz restaurador
#    con animación de partículas curativas y texto de vida recuperada.
# 3. Cuando no esté curando o esté en recarga, dispara rayos láser verdes a los enemigos.
# ==============================================================================
extends Node2D

const INTERVALO_CURACION: float = 3.5
const INTERVALO_DISPARO: float = 1.1
const RANGO_MAXIMO_DISPARO: float = 450.0
const DANO_RAYO_VERDE: float = 24.0
const PORCENTAJE_CURACION_HEROE: float = 0.20

@onready var sprite: Sprite2D = $SpriteDron
@onready var rayo_laser: Line2D = $RayoLaser
@onready var rayo_curacion: Line2D = $RayoCuracion
@onready var particulas_propulsion: CPUParticles2D = $ParticulasPropulsion

var temporizador_curacion: float = 1.0 # Primer pulso pronto tras iniciar
var temporizador_disparo: float = 0.5
var curando_activo: bool = false
var objetivo_enemigo_actual: Node2D = null
var heroe_objetivo_actual: Node2D = null

var tiempo_acumulado: float = 0.0


func _ready() -> void:
	add_to_group("aliados")
	z_index = 15
	if rayo_laser != null:
		rayo_laser.visible = false
	if rayo_curacion != null:
		rayo_curacion.visible = false


func _physics_process(delta: float) -> void:
	tiempo_acumulado += delta

	# Animación cíclica de los 30 frames del dron a 10 fps
	if sprite != null and sprite.hframes > 1:
		sprite.frame = int(tiempo_acumulado * 10.0) % sprite.hframes

	# Movimiento suave de vuelo sobre el escuadrón
	_actualizar_posicion_vuelo(delta)

	# Lógica de acciones tácticas
	temporizador_curacion -= delta
	temporizador_disparo -= delta

	if temporizador_curacion <= 0.0 and not curando_activo:
		var objetivo_cura = _buscar_heroe_mas_herido()
		if objetivo_cura != null:
			_ejecutar_curacion_heroe(objetivo_cura)
			temporizador_curacion = INTERVALO_CURACION
			temporizador_disparo = maxf(temporizador_disparo, 0.8) # Pausa ofensiva breve tras curar
		else:
			# Si todos los héroes están al 100%, reintentar pronto
			temporizador_curacion = 1.2

	if not curando_activo and temporizador_disparo <= 0.0:
		var objetivo_enemigo = _buscar_enemigo_cercano()
		if objetivo_enemigo != null:
			_ejecutar_disparo_laser_verde(objetivo_enemigo)
			temporizador_disparo = INTERVALO_DISPARO


## Calcula el centro del escuadrón y se desplaza suavemente por encima con balanceo
func _actualizar_posicion_vuelo(delta: float) -> void:
	var heroes = get_tree().get_nodes_in_group("heroes")
	var suma_pos: Vector2 = Vector2.ZERO
	var conteo: int = 0

	for h in heroes:
		if h is CharacterBody2D and is_instance_valid(h) and not h.is_queued_for_deletion():
			if "vida_actual" in h and h.vida_actual > 0.0:
				suma_pos += h.global_position
				conteo += 1

	var pos_destino: Vector2 = global_position
	if conteo > 0:
		var centroide: Vector2 = suma_pos / float(conteo)
		# Flota a 52px por encima del grupo con balanceo sinusoidal
		var bobbing_y: float = sin(tiempo_acumulado * 3.0) * 5.0
		var bobbing_x: float = cos(tiempo_acumulado * 1.5) * 8.0
		pos_destino = centroide + Vector2(bobbing_x, -52.0 + bobbing_y)

	global_position = global_position.lerp(pos_destino, delta * 3.5)

	# Orientación visual hacia donde mira o ataca
	if objetivo_enemigo_actual != null and is_instance_valid(objetivo_enemigo_actual):
		var dir_x: float = objetivo_enemigo_actual.global_position.x - global_position.x
		if sprite != null and absf(dir_x) > 10.0:
			sprite.scale.x = 1.0 if dir_x >= 0.0 else -1.0


## Encuentra al héroe vivo con menor porcentaje de salud
func _buscar_heroe_mas_herido() -> Node2D:
	var heroes = get_tree().get_nodes_in_group("heroes")
	var peor_heroe: Node2D = null
	var menor_porcentaje: float = 0.96 # Solo cura si le falta al menos 4% de vida

	for h in heroes:
		if h is CharacterBody2D and is_instance_valid(h) and not h.is_queued_for_deletion():
			if "vida_actual" in h and "vida_maxima" in h and h.vida_actual > 0.0:
				var pct: float = h.vida_actual / maxf(1.0, h.vida_maxima)
				if pct < menor_porcentaje:
					menor_porcentaje = pct
					peor_heroe = h

	return peor_heroe


## Ejecuta el pulso curativo hacia el héroe objetivo con rayo verde y partículas
func _ejecutar_curacion_heroe(heroe: Node2D) -> void:
	curando_activo = true
	heroe_objetivo_actual = heroe

	# Desplegar rayo de curación esmeralda
	if rayo_curacion != null:
		rayo_curacion.clear_points()
		rayo_curacion.add_point(Vector2.ZERO)
		rayo_curacion.add_point(to_local(heroe.global_position))
		rayo_curacion.visible = true

	# Aplicar curación
	var cantidad_cura: float = 35.0
	if "vida_maxima" in heroe:
		cantidad_cura = heroe.vida_maxima * PORCENTAJE_CURACION_HEROE

	if heroe.has_method("curar_vida"):
		heroe.curar_vida(cantidad_cura)
	elif "vida_actual" in heroe and "vida_maxima" in heroe:
		heroe.vida_actual = minf(heroe.vida_maxima, heroe.vida_actual + cantidad_cura)
		if heroe.has_method("actualizar_interfaz_visual"):
			heroe.actualizar_interfaz_visual()

	# Texto flotante verde sobre el héroe
	var escena_raiz = get_tree().current_scene
	if escena_raiz != null:
		var script_num = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
		if script_num != null and script_num.has_method("crear_texto"):
			script_num.crear_texto(escena_raiz, heroe.global_position + Vector2(0.0, -28.0), "+%d PV" % int(cantidad_cura), Color(0.2, 1.4, 0.5), 13)

	# Efecto visual de anillo curativo en el héroe
	_generar_efecto_curacion_en_heroe(heroe.global_position)

	# Fading del rayo curativo tras 0.4s
	var tween = create_tween()
	tween.tween_property(rayo_curacion, "modulate:a", 0.0, 0.4)
	await tween.finished
	if rayo_curacion != null:
		rayo_curacion.visible = false
		rayo_curacion.modulate.a = 1.0
	curando_activo = false
	heroe_objetivo_actual = null


## Genera un destello/anillo curativo en la posición del héroe
func _generar_efecto_curacion_en_heroe(pos: Vector2) -> void:
	var escena_raiz = get_tree().current_scene
	if escena_raiz == null:
		return

	var anillo = Line2D.new()
	anillo.width = 3.0
	anillo.default_color = Color(0.25, 1.4, 0.6, 0.95)
	var pts: PackedVector2Array = PackedVector2Array()
	var segmentos: int = 16
	for i in range(segmentos + 1):
		var ang: float = float(i) * TAU / float(segmentos)
		pts.append(Vector2(cos(ang) * 12.0, sin(ang) * 12.0))
	anillo.points = pts
	anillo.global_position = pos + Vector2(0, -10)
	escena_raiz.add_child(anillo)

	var tw = anillo.create_tween()
	tw.set_parallel(true)
	tw.tween_property(anillo, "scale", Vector2(2.4, 2.4), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(anillo, "modulate:a", 0.0, 0.35)
	tw.finished.connect(func():
		if is_instance_valid(anillo):
			anillo.queue_free()
	)


## Busca el enemigo vivo más cercano dentro del rango
func _buscar_enemigo_cercano() -> Node2D:
	var enemigos = get_tree().get_nodes_in_group("enemigos")
	var mejor_enemigo: Node2D = null
	var menor_dist: float = RANGO_MAXIMO_DISPARO

	for e in enemigos:
		if e is CharacterBody2D and is_instance_valid(e) and not e.is_queued_for_deletion():
			if "vida_actual" in e and e.vida_actual > 0.0:
				var dist: float = global_position.distance_to(e.global_position)
				if dist < menor_dist:
					menor_dist = dist
					mejor_enemigo = e

	return mejor_enemigo


## Dispara un rayo láser verde rápido a un enemigo
func _ejecutar_disparo_laser_verde(enemigo: Node2D) -> void:
	objetivo_enemigo_actual = enemigo

	if rayo_laser != null:
		rayo_laser.clear_points()
		rayo_laser.add_point(Vector2.ZERO)
		rayo_laser.add_point(to_local(enemigo.global_position))
		rayo_laser.visible = true
		rayo_laser.modulate.a = 1.0

		var tw = create_tween()
		tw.tween_property(rayo_laser, "modulate:a", 0.0, 0.14)
		tw.finished.connect(func():
			if rayo_laser != null:
				rayo_laser.visible = false
				rayo_laser.modulate.a = 1.0
		)

	# Impacto de daño al enemigo
	if enemigo.has_method("recibir_dano"):
		enemigo.recibir_dano(DANO_RAYO_VERDE, self)

	# Sonido de disparo del dron
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_aura_dron"):
		GestorGlobal.reproducir_sfx_aura_dron()

	# Destello en punto de impacto
	_generar_destello_impacto(enemigo.global_position)


## Destello visual verde en el punto de impacto del láser
func _generar_destello_impacto(pos: Vector2) -> void:
	var escena_raiz = get_tree().current_scene
	if escena_raiz == null:
		return

	var destello = Line2D.new()
	destello.width = 2.0
	destello.default_color = Color(0.4, 1.5, 0.7, 1.0)
	destello.points = PackedVector2Array([Vector2(-6, 0), Vector2(6, 0), Vector2(0, -6), Vector2(0, 6)])
	destello.global_position = pos
	escena_raiz.add_child(destello)

	var tw = destello.create_tween()
	tw.set_parallel(true)
	tw.tween_property(destello, "scale", Vector2(1.8, 1.8), 0.15)
	tw.tween_property(destello, "modulate:a", 0.0, 0.15)
	tw.finished.connect(func():
		if is_instance_valid(destello):
			destello.queue_free()
	)
