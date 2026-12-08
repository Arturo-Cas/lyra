extends Node2D

# Estrella protectora de Xeno-Cyst
# Actúa como escudo intersector de ataques contra Xeno-Cyst.
# Posee vida propia, velocidad de desplazamiento e intercepta ataques individuales.

signal estrella_destruida(estrella)

@export var vida_maxima: float = 120.0
@export var defensa: float = 0.0
var vida_actual: float = 120.0
@export var velocidad_movimiento: float = 240.0

var xeno_cyst_ref: Node2D = null
var angulo_base: float = 0.0 # 0, PI/2, PI, 3*PI/2 para las 4 esquinas
var radio_orbita: float = 75.0
var desfase_flotacion: float = 0.0
var tiempo_vida: float = 0.0

# Posición asignada alrededor de Xeno-Cyst
var posicion_ancla_relativa: Vector2 = Vector2.ZERO

# Estado de cobertura
var heroe_bloqueado_actual: Node = null
var tiempo_bloqueo_restante: float = 0.0

# Nodos
@onready var sprite: Sprite2D = $Sprite2D
@onready var luz_gema: PointLight2D = $LuzGema
@onready var barra_vida: ProgressBar = $BarraVida
@onready var area_colision: Area2D = $AreaInterceptora

func _ready() -> void:
	var arbol_est: SceneTree = get_tree()
	var escena_nivel = arbol_est.current_scene if arbol_est != null else null
	if escena_nivel != null and "numero_nivel_actual" in escena_nivel:
		var num_nivel: int = int(escena_nivel.get("numero_nivel_actual"))
		if num_nivel >= 6 and num_nivel <= 14:
			var paso_nivel: int = num_nivel - 5
			vida_maxima = snapped(vida_maxima * (1.0 + float(paso_nivel) * 0.10), 1.0)
			defensa += snapped(1.5 + float(paso_nivel) * 0.45, 0.5)
	vida_actual = vida_maxima
	desfase_flotacion = randf_range(0.0, TAU)
	if barra_vida:
		barra_vida.max_value = vida_maxima
		barra_vida.value = vida_actual
		barra_vida.visible = false

	if area_colision:
		area_colision.area_entered.connect(_al_detectar_proyectil)

func configurar(padre_jefe: Node2D, esquina_idx: int) -> void:
	xeno_cyst_ref = padre_jefe
	# 4 esquinas: 0 = Sup-Izq, 1 = Sup-Der, 2 = Inf-Izq, 3 = Inf-Der
	match esquina_idx:
		0:
			posicion_ancla_relativa = Vector2(-70, -70)
			sprite.flip_h = true
			sprite.flip_v = true
		1:
			posicion_ancla_relativa = Vector2(70, -70)
			sprite.flip_h = false
			sprite.flip_v = true
		2:
			posicion_ancla_relativa = Vector2(-70, 45)
			sprite.flip_h = true
			sprite.flip_v = false
		3:
			posicion_ancla_relativa = Vector2(70, 45)
			sprite.flip_h = false
			sprite.flip_v = false

func _process(delta: float) -> void:
	if GestorGlobal != null and "crono_desatada_activa" in GestorGlobal and bool(GestorGlobal.get("crono_desatada_activa")):
		delta *= 0.22
	tiempo_vida += delta

	# Luz parpadeante suave en la gema roja
	if luz_gema:
		luz_gema.energy = 0.8 + 0.5 * sin(tiempo_vida * 4.0 + desfase_flotacion)

	# Movimiento suave de flotación (alejarse y acercarse suavemente)
	var pulso_flotacion: float = sin(tiempo_vida * 2.2 + desfase_flotacion) * 8.0

	var pos_objetivo: Vector2 = Vector2.ZERO
	if xeno_cyst_ref != null and is_instance_valid(xeno_cyst_ref):
		var centro_jefe = xeno_cyst_ref.global_position + Vector2(0, -35)

		if heroe_bloqueado_actual != null and is_instance_valid(heroe_bloqueado_actual) and tiempo_bloqueo_restante > 0.0:
			tiempo_bloqueo_restante -= delta
			# Interceptar: colocarse en la línea recta entre el héroe y Xeno-Cyst
			var dir_al_heroe: Vector2 = (heroe_bloqueado_actual.global_position - centro_jefe).normalized()
			pos_objetivo = centro_jefe + dir_al_heroe * 55.0
		else:
			heroe_bloqueado_actual = null
			var offset_dir = posicion_ancla_relativa.normalized()
			var dist = posicion_ancla_relativa.length() + pulso_flotacion
			pos_objetivo = centro_jefe + offset_dir * dist
	else:
		pos_objetivo = global_position

	# Desplazamiento cinemático fluido con velocidad limitada
	global_position = global_position.move_toward(pos_objetivo, velocidad_movimiento * delta)

## Intenta ordenar a la estrella que intercepte un ataque de un héroe
func intentar_bloquear(heroe_atacante: Node) -> bool:
	if heroe_bloqueado_actual == null or heroe_bloqueado_actual == heroe_atacante:
		heroe_bloqueado_actual = heroe_atacante
		tiempo_bloqueo_restante = 1.2
		return true
	return false

## Intercepción física de proyectiles (flechas de Lyra, etc.)
func _al_detectar_proyectil(area: Area2D) -> void:
	if area == null or not is_instance_valid(area):
		return
	if area.is_in_group("enemigos"):
		return
	if area.has_method("disparar") or area.name.to_lower().find("proyectil") != -1 or area.name.to_lower().find("flecha") != -1:
		var dano = 20.0
		if "dano_impacto" in area:
			dano = area.dano_impacto
		elif "dano" in area:
			dano = area.dano
		recibir_dano(dano)
		generar_destellos_bloqueo(area.global_position)
		area.queue_free()

## Método estándar de daño (llamado por ataques interceptados o directos)
func recibir_dano(cantidad: float, atacante = null) -> void:
	var dano_efectivo: float = maxf(1.0, cantidad - defensa)
	vida_actual -= dano_efectivo
	generar_destellos_bloqueo(global_position)

	if barra_vida:
		barra_vida.visible = true
		barra_vida.value = vida_actual

	# Flash blanco en el sprite
	if sprite:
		sprite.modulate = Color(2.0, 2.0, 2.0, 1.0)
		var tw = create_tween()
		tw.tween_property(sprite, "modulate", Color(1, 1, 1, 1), 0.15)

	if vida_actual <= 0.0:
		destruir_estrella()

func generar_destellos_bloqueo(pos: Vector2) -> void:
	# Efecto de brillo blanco con destellos (chispas)
	var contenedor = get_parent()
	if contenedor == null:
		return

	# Flash blanco central
	var flash = Polygon2D.new()
	flash.polygon = PackedVector2Array([Vector2(-12, -12), Vector2(12, -12), Vector2(12, 12), Vector2(-12, 12)])
	flash.color = Color(2.0, 2.0, 2.0, 1.0)
	flash.global_position = pos
	contenedor.add_child(flash)
	var tw = flash.create_tween()
	tw.tween_property(flash, "scale", Vector2(1.6, 1.6), 0.1)
	tw.parallel().tween_property(flash, "modulate:a", 0.0, 0.15)
	tw.tween_callback(flash.queue_free)

	# 6 chispas que saltan hacia afuera
	for i in range(6):
		var chispa = Line2D.new()
		chispa.width = 2.0
		chispa.default_color = Color(1.8, 1.8, 1.5, 1.0)
		var dir = Vector2.RIGHT.rotated(randf_range(0, TAU))
		chispa.points = PackedVector2Array([Vector2.ZERO, dir * randf_range(8.0, 18.0)])
		chispa.global_position = pos
		contenedor.add_child(chispa)
		var tw_c = chispa.create_tween()
		tw_c.tween_property(chispa, "position", chispa.position + dir * 16.0, 0.2)
		tw_c.parallel().tween_property(chispa, "modulate:a", 0.0, 0.2)
		tw_c.tween_callback(chispa.queue_free)

func destruir_estrella() -> void:
	estrella_destruida.emit(self)
	generar_destellos_bloqueo(global_position)
	queue_free()
