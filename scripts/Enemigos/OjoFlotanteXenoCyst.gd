extends Node2D

# Ojo Flotante de Xeno-Cyst
# Orbita sin patrón aparente, dispara rayos rojos, viaja al muro al recibir orden,
# ataca al héroe más cercano periódicamente, y resiste hasta ser derrotado.

signal ojo_destruido(ojo)

@export var vida_maxima: float = 140.0
@export var defensa: float = 0.0
var vida_actual: float = 140.0
@export var velocidad_vuelo: float = 160.0
@export var rango_ataque: float = 240.0
@export var cadencia_ataque: float = 2.4

var xeno_cyst_ref: Node2D = null
var radio_orbita: float = 110.0
var angulo_actual: float = 0.0
var velocidad_angular: float = 0.8
var ruido_wander: Vector2 = Vector2.ZERO
var tiempo_wander: float = 0.0
var tiempo_vida: float = 0.0

enum EstadoOjo {
	ORBITANDO,
	ATACANDO_MURO,
	ATACANDO_HEROE
}

var estado: EstadoOjo = EstadoOjo.ORBITANDO
var objetivo_actual: Node = null
var temporizador_disparo: float = 1.0
var temporizador_orden_muro: float = 0.0

@export var escena_proyectil: PackedScene = preload("res://escenas/Enemigos/ProyectilRayoOjo.tscn")

@onready var sprite: Sprite2D = $Sprite2D
@onready var barra_vida: ProgressBar = $BarraVida
@onready var area_colision: Area2D = $AreaImpacto

func _ready() -> void:
	var arbol_ojo: SceneTree = get_tree()
	var escena_nivel = arbol_ojo.current_scene if arbol_ojo != null else null
	if escena_nivel != null and "numero_nivel_actual" in escena_nivel:
		var num_nivel: int = int(escena_nivel.get("numero_nivel_actual"))
		if num_nivel >= 6 and num_nivel <= 14:
			var paso_nivel: int = num_nivel - 5
			vida_maxima = snapped(vida_maxima * (1.0 + float(paso_nivel) * 0.10), 1.0)
			defensa += snapped(1.5 + float(paso_nivel) * 0.45, 0.5)
	vida_actual = vida_maxima
	angulo_actual = randf_range(0.0, TAU)
	velocidad_angular = randf_range(0.5, 1.2) * (1.0 if randf() > 0.5 else -1.0)
	radio_orbita = randf_range(95.0, 130.0)

	if barra_vida:
		barra_vida.max_value = vida_maxima
		barra_vida.value = vida_actual
		barra_vida.visible = false

	if area_colision:
		area_colision.area_entered.connect(_al_recibir_area)

func configurar(padre_jefe: Node2D, idx: int) -> void:
	xeno_cyst_ref = padre_jefe
	angulo_actual = (TAU / 4.0) * idx + randf_range(-0.3, 0.3)

func _process(delta: float) -> void:
	if GestorGlobal != null and "crono_desatada_activa" in GestorGlobal and bool(GestorGlobal.get("crono_desatada_activa")):
		delta *= 0.22
	tiempo_vida += delta
	tiempo_wander += delta * 1.5

	# Ruido orgánico para órbita sin patrón aparente
	ruido_wander = Vector2(sin(tiempo_wander * 1.3), cos(tiempo_wander * 0.9)) * 22.0

	match estado:
		EstadoOjo.ORBITANDO:
			_procesar_orbita(delta)
			_procesar_ataque_cercano(delta)

		EstadoOjo.ATACANDO_MURO:
			_procesar_mision_muro(delta)

		EstadoOjo.ATACANDO_HEROE:
			_procesar_mision_heroe(delta)

func _procesar_orbita(delta: float) -> void:
	angulo_actual += velocidad_angular * delta
	if angulo_actual > TAU: angulo_actual -= TAU
	elif angulo_actual < 0: angulo_actual += TAU

	var centro_jefe = Vector2.ZERO
	if xeno_cyst_ref != null and is_instance_valid(xeno_cyst_ref):
		centro_jefe = xeno_cyst_ref.global_position + Vector2(0, -35)
	else:
		centro_jefe = global_position

	var pos_deseada = centro_jefe + Vector2(cos(angulo_actual), sin(angulo_actual)) * radio_orbita + ruido_wander
	global_position = global_position.move_toward(pos_deseada, velocidad_vuelo * delta)

func _procesar_ataque_cercano(delta: float) -> void:
	temporizador_disparo -= delta
	if temporizador_disparo <= 0.0:
		temporizador_disparo = cadencia_ataque + randf_range(-0.3, 0.3)
		var heroe_cercano = _buscar_heroe_mas_cercano()
		if heroe_cercano != null and global_position.distance_to(heroe_cercano.global_position) <= rango_ataque:
			_disparar_rayo(heroe_cercano.global_position)

func _procesar_mision_muro(delta: float) -> void:
	var arbol_muro: SceneTree = get_tree()
	var nivel = arbol_muro.current_scene if arbol_muro != null else null
	var muro = null
	if nivel != null and "muro_defensa" in nivel and nivel.muro_defensa != null:
		muro = nivel.muro_defensa

	if muro == null or not is_instance_valid(muro):
		estado = EstadoOjo.ORBITANDO
		return

	var pos_muro: Vector2 = muro.global_position
	if muro.has_method("obtener_punto_ataque_cercano"):
		pos_muro = muro.obtener_punto_ataque_cercano(global_position)

	var dist = global_position.distance_to(pos_muro)
	if dist > (rango_ataque * 0.75):
		global_position = global_position.move_toward(pos_muro, velocidad_vuelo * 1.3 * delta)
	else:
		# En rango para atacar al muro
		temporizador_disparo -= delta
		if temporizador_disparo <= 0.0:
			temporizador_disparo = cadencia_ataque * 0.8
			_disparar_rayo(pos_muro, true)

	temporizador_orden_muro -= delta
	if temporizador_orden_muro <= 0.0:
		estado = EstadoOjo.ORBITANDO

func _procesar_mision_heroe(delta: float) -> void:
	if objetivo_actual == null or not is_instance_valid(objetivo_actual):
		estado = EstadoOjo.ORBITANDO
		return

	var pos_heroe = objetivo_actual.global_position
	var dist = global_position.distance_to(pos_heroe)
	if dist > (rango_ataque * 0.75):
		global_position = global_position.move_toward(pos_heroe, velocidad_vuelo * 1.2 * delta)
	else:
		temporizador_disparo -= delta
		if temporizador_disparo <= 0.0:
			temporizador_disparo = cadencia_ataque
			_disparar_rayo(pos_heroe)

	temporizador_orden_muro -= delta
	if temporizador_orden_muro <= 0.0:
		estado = EstadoOjo.ORBITANDO

func ordenar_atacar_muro(duracion: float = 7.0) -> void:
	estado = EstadoOjo.ATACANDO_MURO
	temporizador_orden_muro = duracion

func ordenar_atacar_heroe(heroe: Node, duracion: float = 6.0) -> void:
	estado = EstadoOjo.ATACANDO_HEROE
	objetivo_actual = heroe
	temporizador_orden_muro = duracion

func _disparar_rayo(destino: Vector2, hacia_muro: bool = false) -> void:
	if escena_proyectil == null:
		return
	var proyectil = escena_proyectil.instantiate()
	var dir = (destino - global_position).normalized()
	var contenedor = get_parent()
	if contenedor:
		contenedor.add_child(proyectil)
		if proyectil.has_method("disparar"):
			proyectil.disparar(global_position, dir, 16.0, hacia_muro)

	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_ojo_xeno_cyst_laser"):
		GestorGlobal.reproducir_sfx_ojo_xeno_cyst_laser()

	# Flash en el sprite del ojo al disparar
	if sprite:
		sprite.modulate = Color(1.8, 0.5, 0.5, 1.0)
		var tw = create_tween()
		tw.tween_property(sprite, "modulate", Color(1, 1, 1, 1), 0.12)

func _buscar_heroe_mas_cercano() -> Node:
	var _arbol_grp_187_1 := get_tree()
	var heroes: Array[Node] = []
	if _arbol_grp_187_1 != null:
		heroes = _arbol_grp_187_1.get_nodes_in_group("heroes")
	var mas_cercano: Node = null
	var min_dist: float = 999999.0
	for h in heroes:
		if is_instance_valid(h) and ("vida_actual" not in h or h.vida_actual > 0.0):
			var d = global_position.distance_to(h.global_position)
			if d < min_dist:
				min_dist = d
				mas_cercano = h
	return mas_cercano

func _al_recibir_area(area: Area2D) -> void:
	if area == null or not is_instance_valid(area):
		return
	if area.is_in_group("enemigos"):
		return
	if area.name.to_lower().find("proyectil") != -1 or area.name.to_lower().find("flecha") != -1:
		var d = 20.0
		if "dano_impacto" in area: d = area.dano_impacto
		elif "dano" in area: d = area.dano
		recibir_dano(d)
		area.queue_free()

func recibir_dano(cantidad: float, atacante = null) -> void:
	var dano_efectivo: float = maxf(1.0, cantidad - defensa)
	vida_actual -= dano_efectivo
	if barra_vida:
		barra_vida.visible = true
		barra_vida.value = vida_actual

	if sprite:
		sprite.modulate = Color(2.0, 1.0, 1.0, 1.0)
		var tw = create_tween()
		tw.tween_property(sprite, "modulate", Color(1, 1, 1, 1), 0.15)

	if vida_actual <= 0.0:
		destruir_ojo()

func destruir_ojo() -> void:
	ojo_destruido.emit(self)
	# Partículas de colapso
	var flash = Polygon2D.new()
	flash.polygon = PackedVector2Array([Vector2(-10, -10), Vector2(10, -10), Vector2(10, 10), Vector2(-10, 10)])
	flash.color = Color(1.8, 0.2, 0.4, 1.0)
	flash.global_position = global_position
	get_parent().add_child(flash)
	var tw = flash.create_tween()
	tw.tween_property(flash, "scale", Vector2(1.5, 1.5), 0.15)
	tw.parallel().tween_property(flash, "modulate:a", 0.0, 0.15)
	tw.tween_callback(flash.queue_free)
	queue_free()
