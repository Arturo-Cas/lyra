# ==============================================================================
# SCRIPT DEL HUEVO DE CORAZA HEMÁTICA: HuevoCoraza.gd
# ==============================================================================
# Estructura biológica depositada por la Coraza Hemática:
# - Vida moderada/baja (destructible por ataques de los héroes).
# - Seleccionable manualmente por el jugador con clic (muestra círculo rojo).
# - Eclosiona periódicamente engendrando un Trombo Vástago.
# - Reproduce animación de eclosión al generar y animación de destrucción al morir.
# ==============================================================================
extends CharacterBody2D

signal huevo_destruido(huevo_instancia: CharacterBody2D)

@export var vida_maxima: float = 85.0
@export var defensa: float = 2.0
@export var intervalo_eclosion: float = 7.0
@export var escena_vastago: PackedScene = preload("res://escenas/Enemigos/TromboVastago.tscn")
@export var escena_enemigo_basico: PackedScene = preload("res://escenas/Enemigos/EnemigoTentaculos.tscn")

var vida_actual: float = 85.0
var temporizador_eclosion: float = 0.0
var esta_muriendo: bool = false
var esta_marcado_como_objetivo: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var barra_vida: ProgressBar = $BarraVida
@onready var animation_player: AnimationPlayer = $AnimationPlayer
var circulo_objetivo_rojo: Node2D = null

func _obtener_escena_actual() -> Node:
	if not is_inside_tree():
		return null
	var arbol: SceneTree = get_tree()
	return arbol.current_scene if arbol != null else null

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	add_to_group("enemigos")
	add_to_group("huevos_coraza") # Para límite de 2 huevos simultáneos
	input_pickable = true
	var escena_nivel = _obtener_escena_actual()
	if escena_nivel != null and "numero_nivel_actual" in escena_nivel:
		var num_nivel: int = int(escena_nivel.get("numero_nivel_actual"))
		if num_nivel >= 6 and num_nivel <= 14:
			var paso_nivel: int = num_nivel - 5
			vida_maxima = snapped(vida_maxima * (1.15 + float(paso_nivel - 1) * 0.13), 1.0)
			defensa += snapped(1.0 + float(paso_nivel) * 0.6, 0.5)
	vida_actual = vida_maxima
	temporizador_eclosion = intervalo_eclosion

	if barra_vida != null:
		barra_vida.max_value = vida_maxima
		barra_vida.value = vida_actual
		barra_vida.visible = false

	_inicializar_circulo_objetivo_rojo()

	# Inicia con una animación elástica de nacimiento
	scale = Vector2(0.1, 0.1)
	var tw = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2.ONE, 0.45)

var eclosionando: bool = false
var escala_base_sprite: Vector2 = Vector2(0.20, 0.20)

func _physics_process(delta: float) -> void:
	if esta_muriendo:
		return

	var factor_t: float = GestorGlobal.obtener_factor_tiempo_enemigo() if (GestorGlobal != null and GestorGlobal.has_method("obtener_factor_tiempo_enemigo")) else 1.0
	delta *= factor_t
	if animation_player != null:
		animation_player.speed_scale = factor_t

	# Palpitación orgánica mientras no esté eclosionando un vástago
	if not eclosionando and sprite != null:
		var tiempo: float = Time.get_ticks_msec() * 0.001
		var ciclo_latido: float = fmod(tiempo * 1.5, 1.0)
		var factor_latido: float = 1.0
		if ciclo_latido < 0.18:
			factor_latido = 1.0 + sin((ciclo_latido / 0.18) * PI) * 0.18
		elif ciclo_latido < 0.36:
			factor_latido = 1.0 + sin(((ciclo_latido - 0.18) / 0.18) * PI) * 0.10
		sprite.scale = escala_base_sprite * factor_latido

	# Temporizador para eclosionar y generar un Trombo Vástago
	temporizador_eclosion -= delta
	if temporizador_eclosion <= 0.0 and not eclosionando:
		temporizador_eclosion = intervalo_eclosion
		eclosionar_vastago()

func _esperar_tiempo_huevo(duracion: float) -> bool:
	var rest: float = duracion
	while rest > 0.0 and is_instance_valid(self) and is_inside_tree() and not esta_muriendo:
		await get_tree().physics_frame
		var factor_t: float = GestorGlobal.obtener_factor_tiempo_enemigo() if (GestorGlobal != null and GestorGlobal.has_method("obtener_factor_tiempo_enemigo")) else 1.0
		rest -= get_physics_process_delta_time() * factor_t
	return is_instance_valid(self) and not esta_muriendo

## Reproduce la animación de eclosión e engendra al Trombo Vástago
func eclosionar_vastago() -> void:
	eclosionando = true
	if animation_player != null and animation_player.has_animation("eclosion"):
		animation_player.play("eclosion")

	# Sincronizado exactamente con el fotograma de apertura máxima (frame 4, a ~0.88s)
	if await _esperar_tiempo_huevo(0.88):
		_engendrar_trombo()
	else:
		eclosionando = false
		return

	# Al terminar la animación completa (1.32s - 0.88s = 0.44s), regresar al estado idle palpitante
	await _esperar_tiempo_huevo(0.44)
	eclosionando = false
	if is_instance_valid(self) and not esta_muriendo and animation_player != null and animation_player.has_animation("idle"):
		animation_player.play("idle")

func _engendrar_trombo() -> void:
	# Seleccionar qué enemigo engendrar: puede ser el Trombo Vástago o el Enemigo Básico verde (50% de probabilidad o alternado)
	var escena_a_usar: PackedScene = escena_vastago
	var es_basico: bool = randf() < 0.50
	if es_basico and escena_enemigo_basico != null:
		escena_a_usar = escena_enemigo_basico
	elif escena_a_usar == null and escena_enemigo_basico != null:
		escena_a_usar = escena_enemigo_basico

	if escena_a_usar == null:
		return

	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_huevo_eclosion"):
		GestorGlobal.reproducir_sfx_huevo_eclosion()

	var enemigo_nacido = escena_a_usar.instantiate() as CharacterBody2D
	if enemigo_nacido == null:
		return

	# Nace exactamente de la cavidad/boca que se abre en el huevo
	# Posición del sprite (0, -20) con offset de la boca (-4, -71) * escala 0.20 ~= (0, -34)
	var punto_apertura: Vector2 = global_position + Vector2(0.0, -34.0)
	enemigo_nacido.global_position = punto_apertura
	enemigo_nacido.name = ("EnemigoBasico_Huevo_" if es_basico else "TromboVastago_Huevo_") + str(Time.get_ticks_msec())

	var contenedor = get_parent()
	if contenedor != null:
		contenedor.add_child(enemigo_nacido)
	else:
		var escena_huevo_dest = _obtener_escena_actual()
		if escena_huevo_dest != null:
			escena_huevo_dest.add_child(enemigo_nacido)

	# Notificar al nivel de batalla si es posible para rastreo de oleada
	var nivel = _obtener_escena_actual()
	if nivel != null and "enemigos_en_batalla" in nivel:
		nivel.enemigos_en_batalla.append(enemigo_nacido)
		if enemigo_nacido.has_signal("enemigo_muerto"):
			enemigo_nacido.enemigo_muerto.connect(nivel._al_morir_enemigo)

	# Mecánica de expulsión balística (escupido hacia arriba y caída en arco al suelo)
	# Durante el vuelo en el aire, queda incapacitado para atacar
	_animar_dispersion_escupido(enemigo_nacido, punto_apertura)

## Anima la trayectoria en parábola por el aire donde el enemigo no puede atacar hasta tocar el suelo
func _animar_dispersion_escupido(enemigo_nacido: CharacterBody2D, punto_origen: Vector2) -> void:
	# Deshabilitar ataques o aturdir temporalmente mientras viaja por el aire
	if enemigo_nacido.has_method("aplicar_aturdimiento"):
		enemigo_nacido.aplicar_aturdimiento(0.75)
	if "listo_para_atacar" in enemigo_nacido:
		enemigo_nacido.listo_para_atacar = false

	# Punto de destino en el suelo (abajo y con dispersión lateral)
	var offset_x: float = randf_range(-40.0, 40.0)
	var offset_y: float = randf_range(16.0, 38.0)
	var punto_aterrizaje: Vector2 = global_position + Vector2(offset_x, offset_y)

	# Altura del arco (hacia arriba)
	var altura_salto: float = 48.0
	var duracion_vuelo: float = 0.65

	# Escala inicial compacta que se expande al caer
	var escala_final: Vector2 = enemigo_nacido.scale
	enemigo_nacido.scale = escala_final * 0.35

	var tween_salto = enemigo_nacido.create_tween()
	# Interpolación de posición en X continua
	tween_salto.tween_property(enemigo_nacido, "global_position:x", punto_aterrizaje.x, duracion_vuelo)
	# Escala a normal al aterrizar
	tween_salto.parallel().tween_property(enemigo_nacido, "scale", escala_final, duracion_vuelo)

	# Arco vertical con dos tramos (subida y bajada)
	var apogeo_y: float = punto_origen.y - altura_salto
	var tween_y = enemigo_nacido.create_tween()
	tween_y.set_trans(Tween.TRANS_QUAD)
	# Subida desacelerada (EASE_OUT)
	tween_y.set_ease(Tween.EASE_OUT)
	tween_y.tween_property(enemigo_nacido, "global_position:y", apogeo_y, duracion_vuelo * 0.42)
	# Caída acelerada (EASE_IN)
	tween_y.set_ease(Tween.EASE_IN)
	tween_y.tween_property(enemigo_nacido, "global_position:y", punto_aterrizaje.y, duracion_vuelo * 0.58)

	tween_y.tween_callback(func():
		if enemigo_nacido != null and is_instance_valid(enemigo_nacido) and not enemigo_nacido.is_queued_for_deletion():
			# Pequeño aplastamiento de impacto contra el suelo
			var tw_rebote = enemigo_nacido.create_tween()
			tw_rebote.tween_property(enemigo_nacido, "scale", escala_final * Vector2(1.15, 0.85), 0.08)
			tw_rebote.tween_property(enemigo_nacido, "scale", escala_final, 0.12)
			# Ahora sí, en el suelo puede comenzar a acechar y combatir
			if "listo_para_atacar" in enemigo_nacido:
				enemigo_nacido.listo_para_atacar = true

			# En niveles de defensa (9 y 10), su primer objetivo inmediato es el Muro defensivo
			var nivel_actual = _obtener_escena_actual()
			if nivel_actual != null and "muro_defensa" in nivel_actual and nivel_actual.muro_defensa != null:
				var muro = nivel_actual.muro_defensa
				if is_instance_valid(muro) and muro.vida_actual > 0.0:
					if "atacando_muro_temporal" in enemigo_nacido:
						enemigo_nacido.atacando_muro_temporal = true
					if "objetivo_actual" in enemigo_nacido:
						enemigo_nacido.objetivo_actual = muro
					# Ataca al muro durante unos segundos (ej. 5 a 8s) y luego cambia a un héroe
					if "temporizador_ataque_muro" in enemigo_nacido:
						enemigo_nacido.temporizador_ataque_muro = randf_range(5.0, 8.0)
					print("[HuevoCoraza] Patógeno recién nacido fija prioritariamente al Muro como primer objetivo.")
	)

## Recepción de daño directo de los héroes
func recibir_dano(cantidad: float, atacante = null) -> void:
	if esta_muriendo or vida_actual <= 0.0:
		return

	var dano_efectivo = max(1.0, cantidad - defensa)
	vida_actual -= dano_efectivo

	if barra_vida != null:
		barra_vida.visible = true
		barra_vida.value = max(0.0, vida_actual)

	# Parpadeo de impacto blanco
	if sprite != null:
		var tw = create_tween()
		tw.tween_property(sprite, "modulate", Color(2.0, 2.0, 2.0, 1.0), 0.06)
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.08)

	if vida_actual <= 0.0:
		morir()

## Restaura vida a la estructura celular del huevo (soporte de aliados como Nexo Ígneo)
func curar(cantidad: float) -> void:
	if esta_muriendo or vida_actual <= 0.0:
		return
	vida_actual = minf(vida_maxima, vida_actual + cantidad)
	if barra_vida != null:
		barra_vida.value = vida_actual
		if vida_actual < vida_maxima:
			barra_vida.visible = true

	# Texto flotante verde de curación (+XX)
	var script_numero = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
	if script_numero != null and script_numero.has_method("crear_numero"):
		var escena_raiz = _obtener_escena_actual()
		var contenedor = escena_raiz.get_node_or_null("Entidades") if escena_raiz != null else null
		if contenedor == null: contenedor = get_parent()
		script_numero.crear_numero(contenedor, global_position + Vector2(0.0, -22.0), cantidad, Color(0.3, 2.4, 0.6), "+")

	# Animación visual de sanación
	var script_anim = load("res://scripts/Efectos/AnimacionCuracionEnemigo.gd")
	if script_anim != null and script_anim.has_method("aplicar_a_enemigo"):
		script_anim.aplicar_a_enemigo(self, cantidad)

func morir() -> void:
	if esta_muriendo:
		return
	esta_muriendo = true

	# Limpiar selección en GestorGlobal si estaba marcado
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and "objetivo_enemigo_marcado" in gestor:
		if gestor.objetivo_enemigo_marcado == self:
			gestor.limpiar_objetivo_marcado()

	huevo_destruido.emit(self)

	if animation_player != null and animation_player.has_animation("destruido"):
		animation_player.play("destruido")
		var tw = create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.6).set_delay(0.2)
		tw.tween_callback(queue_free)
	else:
		var tw = create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.3)
		tw.tween_callback(queue_free)

## Detección de clic o toque directo sobre el huevo para marcarlo como objetivo prioritario
func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		# Si hay un héroe seleccionado actualmente para moverlo, no se puede seleccionar como objetivo
		var nivel_actual = _obtener_escena_actual()
		if nivel_actual != null and "heroe_seleccionado" in nivel_actual and nivel_actual.heroe_seleccionado != null:
			return

		var gestor = get_node_or_null("/root/GestorGlobal")
		if gestor != null and "fijar_objetivo_marcado" in gestor:
			if gestor.objetivo_enemigo_marcado == self:
				gestor.limpiar_objetivo_marcado()
			else:
				gestor.fijar_objetivo_marcado(self)
		get_viewport().set_input_as_handled()

## Activa o desactiva visualmente el indicador rojo de objetivo manual
func establecer_marcado_como_objetivo(marcado: bool) -> void:
	esta_marcado_como_objetivo = marcado
	if circulo_objetivo_rojo != null:
		circulo_objetivo_rojo.visible = marcado

## Inicializa la flecha roja indicadora de objetivo manual sobre el huevo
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
		circulo_objetivo_rojo.configurar_altura(-36.0)

	circulo_objetivo_rojo.visible = esta_marcado_como_objetivo
