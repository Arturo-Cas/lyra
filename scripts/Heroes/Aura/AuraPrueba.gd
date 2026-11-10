class_name AuraPrueba
extends CharacterBody2D

## =============================================================================
## AuraPrueba.gd (Banco de Pruebas de Animaciones y Combate para la heroína Aura)
##
## Gestiona:
## 1. Sprite2D único intercambiando texturas de spritesheets:
##    - "idle": 10 fotogramas (Aura Idle, 48x48)
##    - "move": 8 fotogramas (Caminar, 48x48)
##    - "attack": 9 fotogramas (Aura ataque, 128x80)
##    - "curar": 6 fotogramas (Aura curacion, 48x48)
## 2. AnimationPlayer para reproducir idle, move, attack y curar con
##    filtro de textura Nearest para nitidez estricta de Pixel Art.
## 3. Habilidad de Curación (Tecla "E"):
##    - Ejecuta la animación "curar" restaurando vida.
##    - Activa el aura visual y partículas de bio-energía verde a su alrededor.
## 4. Combate a distancia con báculo (Rayo de energía):
##    - Auto-ataque automático al entrar en rango contra maniquí/enemigos.
##    - Activación manual con Barra Espaciadora o tecla J.
## 5. Movimiento fluido con WASD / Flechas direccionales y volteo horizontal (flip_h).
## =============================================================================

# --- CONSTANTES DE CONFIGURACIÓN DE SPRITESHEETS ---
const TEXTURAS: Dictionary = {
	"idle": {
		"ruta": "res://Assets/Heroes/Aura/Secuencias_48x48/Aura Idle/spritesheet.png",
		"hframes": 10,
		"vframes": 1,
		"offset": Vector2(0, -18)
	},
	"move": {
		"ruta": "res://Assets/Heroes/Aura/Secuencias_48x48/Caminar/spritesheet.png",
		"hframes": 8,
		"vframes": 1,
		"offset": Vector2(0, -18)
	},
	"attack": {
		"ruta": "res://Assets/Heroes/Aura/Secuencias_48x48/Aura ataque/spritesheet.png",
		"hframes": 9,
		"vframes": 1,
		"offset": Vector2(0, -18)
	},
	"curar": {
		"ruta": "res://Assets/Heroes/Aura/Secuencias_48x48/Aura curacion/spritesheet.png",
		"hframes": 6,
		"vframes": 1,
		"offset": Vector2(0, -18)
	}
}

# --- PARÁMETROS CONFIGURABLES ---
@export_group("Movimiento y Combate")
@export var velocidad_movimiento: float = 120.0
@export var rango_ataque: float = 180.0 ## Rango de ataque a distancia con báculo (proyectil/rayo)
@export var dano_ataque: float = 35.0
@export var tiempo_recuperacion_ataque: float = 0.25 ## Tiempo mínimo de reposo tras el ataque antes de encadenar otro

@export_group("Habilidad de Curación")
@export var cantidad_curacion: float = 40.0 ## Cantidad de salud restaurada al curar
@export var duracion_area_curacion: float = 3.0 ## Duración activa del área verde en el suelo
@export var cooldown_curacion: float = 4.0 ## Tiempo de recarga de la habilidad de curación
@export var vida_maxima: float = 100.0
@export var vida_actual: float = 60.0 ## Empieza con daño parcial para probar la curación

# --- REFERENCIAS A NODOS ---
@onready var visual: Node2D = $Visual
@onready var sprite: Sprite2D = $Visual/Sprite2D
@onready var punto_baculo: Marker2D = get_node_or_null("Visual/PuntoBaculo")
@onready var rayo_visual: Line2D = get_node_or_null("RayoVisual")
@onready var rayo_nucleo: Line2D = get_node_or_null("RayoVisual/RayoNucleo")
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var hitbox_melee: Area2D = get_node_or_null("HitboxMelee")
@onready var sensor_enemigos: Area2D = get_node_or_null("SensorEnemigos")
@onready var info_label: Label = get_node_or_null("HUDPrueba/InfoOverlay")

# Nodos dinámicos del área de curación en el suelo (perspectiva 2.5D)
var area_curacion_visual: Node2D = null
var particulas_curacion: CPUParticles2D = null
var circulo_halo_curacion: Node2D = null
var _tween_curacion: Tween = null

# --- ESTADO INTERNO ---
var estado_actual: String = ""
var texturas_cargadas: Dictionary = {}
var enemigo_objetivo: Node2D = null
var dano_aplicado_en_este_ataque: bool = false
var _cooldown_ataque_restante: float = 0.0
var _cooldown_curacion_restante: float = 0.0
var _rayo_activo: bool = false


func _ready() -> void:
	# Asegurar filtro Nearest Neighbor en el Sprite para pixel art nítido
	if sprite:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	if rayo_visual:
		rayo_visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rayo_visual.visible = false
	if rayo_nucleo:
		rayo_nucleo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_precargar_texturas()
	_desactivar_hitbox_melee()
	_crear_efecto_visual_curacion()

	if animation_player:
		animation_player.animation_finished.connect(_on_animation_finished)

	_cambiar_estado("idle")


func _physics_process(delta: float) -> void:
	if _cooldown_ataque_restante > 0.0:
		_cooldown_ataque_restante = maxf(0.0, _cooldown_ataque_restante - delta)

	if _cooldown_curacion_restante > 0.0:
		_cooldown_curacion_restante = maxf(0.0, _cooldown_curacion_restante - delta)

	_procesar_movimiento()
	_actualizar_objetivo_enemigo()
	if _rayo_activo:
		_actualizar_geometria_rayo()
	_determinar_estado_animacion()
	_actualizar_overlay_info()


## Precarga los Texture2D para rendimiento óptimo
func _precargar_texturas() -> void:
	for nombre in TEXTURAS:
		var ruta: String = TEXTURAS[nombre]["ruta"]
		if ResourceLoader.exists(ruta):
			texturas_cargadas[nombre] = load(ruta)
		else:
			push_warning("[AuraPrueba] No se encontró la textura: " + ruta)


## Control por teclado: Ataque manual con Espacio / J, Curación con E
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		# Activación de habilidad de Curación con la tecla "E" o acción configurada
		if event.keycode == KEY_E or (InputMap.has_action("habilidad_aura") and Input.is_action_just_pressed("habilidad_aura")):
			activar_curacion()
			return

		if event.keycode == KEY_SPACE or event.keycode == KEY_J:
			if estado_actual != "attack" and estado_actual != "curar":
				_cambiar_estado("attack")


## Activa la habilidad de curación con animación y efectos visuales de partículas
func activar_curacion() -> void:
	if estado_actual == "curar":
		return

	if _cooldown_curacion_restante > 0.0:
		print("[AuraPrueba] Habilidad de curación en recarga: %.1fs restantes" % _cooldown_curacion_restante)
		return

	_cooldown_curacion_restante = cooldown_curacion
	_ocultar_rayo()
	_cambiar_estado("curar")

	# Sanar al personaje
	var vida_anterior := vida_actual
	vida_actual = minf(vida_maxima, vida_actual + cantidad_curacion)
	print("[AuraPrueba] ¡Aura canaliza energía bio-curativa! (+%.1f HP -> %.1f/%.1f HP)" % [
		vida_actual - vida_anterior,
		vida_actual,
		vida_maxima
	])

	# Desplegar área visual verde con partículas de energía
	_disparar_efecto_visual_curacion()


## Crea los nodos del área visual verde de sanación y partículas con perspectiva de suelo 2.5D
func _crear_efecto_visual_curacion() -> void:
	area_curacion_visual = Node2D.new()
	area_curacion_visual.name = "AreaCuracionVisual"
	# Posicionado exactamente a ras de suelo en los pies de Aura (Y = 1.0)
	area_curacion_visual.position = Vector2(0, 1.0)
	# Renderizar por debajo de Aura (z_index = -1) para que los pies y cuerpo queden por delante
	area_curacion_visual.z_index = -1
	area_curacion_visual.visible = false
	add_child(area_curacion_visual)

	# 1. Elipse pronunciada en el suelo: compresión vertical scale.y = 0.28 (estilo isométrico / 2.5D plano)
	circulo_halo_curacion = Node2D.new()
	circulo_halo_curacion.name = "HaloCuracion"
	circulo_halo_curacion.scale = Vector2(1.0, 0.28)
	circulo_halo_curacion.draw.connect(_dibujar_halo_curacion)
	area_curacion_visual.add_child(circulo_halo_curacion)

	# 2. Emisor continuo de partículas durante el tiempo de soporte activo
	particulas_curacion = CPUParticles2D.new()
	particulas_curacion.name = "ParticulasCuracion"
	particulas_curacion.emitting = false
	particulas_curacion.one_shot = false # Emisión sostenida durante la duración activa
	particulas_curacion.amount = 45
	particulas_curacion.lifetime = 1.4 # Partículas más duraderas flotando hacia arriba
	particulas_curacion.explosiveness = 0.05
	particulas_curacion.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Base de emisión elipsoidal plana en el suelo
	particulas_curacion.scale = Vector2(1.0, 0.28)
	particulas_curacion.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	particulas_curacion.emission_sphere_radius = 42.0
	particulas_curacion.gravity = Vector2(0, -75) # Ascenso fluido hacia arriba
	particulas_curacion.initial_velocity_min = 8.0
	particulas_curacion.initial_velocity_max = 24.0
	particulas_curacion.scale_amount_min = 2.0
	particulas_curacion.scale_amount_max = 3.5
	particulas_curacion.color = Color(0.35, 1.3, 0.55, 1.0) # Verde esmeralda bioluminiscente

	# Rampa de desvanecimiento suave de color
	var grad = Gradient.new()
	grad.set_color(0, Color(0.9, 1.5, 0.9, 1.0)) # Centro blanco-verde radiante
	grad.add_point(0.2, Color(0.35, 1.3, 0.55, 0.95)) # Verde esmeralda
	grad.add_point(0.7, Color(0.15, 1.1, 0.4, 0.7)) # Verde bio-energético
	grad.set_color(1, Color(0.05, 0.8, 0.2, 0.0)) # Disipación transparente
	particulas_curacion.color_ramp = grad

	area_curacion_visual.add_child(particulas_curacion)


## Dibuja proceduralmente el campo circular con ondas de pulso y runas de energía
func _dibujar_halo_curacion() -> void:
	if not circulo_halo_curacion:
		return

	# Disco base translúcido amplio de curación sobre el suelo
	circulo_halo_curacion.draw_circle(Vector2.ZERO, 46.0, Color(0.12, 0.85, 0.35, 0.28))
	# Anillo exterior brillante
	circulo_halo_curacion.draw_arc(Vector2.ZERO, 46.0, 0, TAU, 40, Color(0.4, 1.45, 0.65, 0.95), 2.5)
	# Anillo intermedio radiante
	circulo_halo_curacion.draw_arc(Vector2.ZERO, 32.0, 0, TAU, 32, Color(0.65, 1.55, 0.8, 0.85), 1.8)
	# Anillo interior concéntrico
	circulo_halo_curacion.draw_arc(Vector2.ZERO, 18.0, 0, TAU, 24, Color(0.85, 1.65, 0.95, 0.75), 1.2)


## Anima el despliegue del halo y mantiene la zona activa durante `duracion_area_curacion`
func _disparar_efecto_visual_curacion() -> void:
	if not area_curacion_visual:
		return

	if _tween_curacion and _tween_curacion.is_valid():
		_tween_curacion.kill()

	area_curacion_visual.visible = true
	area_curacion_visual.scale = Vector2(0.2, 0.2)
	area_curacion_visual.modulate = Color(1.2, 1.5, 1.2, 0.0)

	if particulas_curacion:
		particulas_curacion.emitting = true

	_tween_curacion = create_tween()
	_tween_curacion.set_parallel(true)
	# 1. Expansión elástica radiante inicial (0.28s)
	_tween_curacion.tween_property(area_curacion_visual, "scale", Vector2(1.15, 1.15), 0.28)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_curacion.tween_property(area_curacion_visual, "modulate:a", 1.0, 0.2)

	# 2. Asentar a tamaño completo (escala 1.0)
	_tween_curacion.chain().tween_property(area_curacion_visual, "scale", Vector2(1.0, 1.0), 0.2)

	# 3. Permanencia activa prolongada en el suelo
	var tiempo_permanencia: float = maxf(0.5, duracion_area_curacion - 0.7)
	_tween_curacion.chain().tween_interval(tiempo_permanencia)

	# 4. Detener emisión continua para dejar que las partículas restantes asciendan y se disipen
	_tween_curacion.chain().tween_callback(func():
		if particulas_curacion:
			particulas_curacion.emitting = false
	)

	# 5. Desvanecimiento suave del disco y círculos de energía
	_tween_curacion.chain().tween_property(area_curacion_visual, "modulate:a", 0.0, 0.6)
	_tween_curacion.chain().tween_callback(func():
		area_curacion_visual.visible = false
	)


## Procesa el desplazamiento 2D
func _procesar_movimiento() -> void:
	# Si está ejecutando ataque o curación, se bloquea el movimiento
	if estado_actual == "attack" or estado_actual == "curar":
		velocity = Vector2.ZERO
		move_and_slide()
		# Mantener orientación hacia el objetivo si existe durante ataque
		if estado_actual == "attack" and enemigo_objetivo and is_instance_valid(enemigo_objetivo):
			var dir_enemigo = signf(enemigo_objetivo.global_position.x - global_position.x)
			if dir_enemigo != 0.0:
				_ajustar_orientacion(dir_enemigo)
		return

	var direccion := Vector2.ZERO

	if Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D):
		direccion.x += 1.0
	if Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A):
		direccion.x -= 1.0
	if Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S):
		direccion.y += 1.0
	if Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_W):
		direccion.y -= 1.0

	direccion = direccion.normalized()
	velocity = direccion * velocidad_movimiento
	move_and_slide()

	# Orientación visual de Aura
	if direccion.x != 0.0:
		_ajustar_orientacion(signf(direccion.x))
	elif enemigo_objetivo and is_instance_valid(enemigo_objetivo) and velocity.is_zero_approx():
		var dir_enemigo = signf(enemigo_objetivo.global_position.x - global_position.x)
		if dir_enemigo != 0.0:
			_ajustar_orientacion(dir_enemigo)


func _ajustar_orientacion(signo: float) -> void:
	if visual:
		visual.scale.x = signo
	if hitbox_melee:
		hitbox_melee.position.x = absf(hitbox_melee.position.x) * signo


## Determina qué animación reproducir: curación, movimiento, ataque al estar cerca, o idle
func _determinar_estado_animacion() -> void:
	# 1. Si está canalizando curación, completar el ciclo de animación
	if estado_actual == "curar":
		return

	# 2. Si se está moviendo, siempre tiene prioridad la animación de movimiento
	if not velocity.is_zero_approx():
		_cambiar_estado("move")
		return

	# 3. Si se está reproduciendo el ataque, dejar que complete su ciclo
	if estado_actual == "attack":
		return

	# 4. Si está quieta y cerca del enemigo (rango de combate), atacar
	if enemigo_objetivo and is_instance_valid(enemigo_objetivo):
		var distancia := global_position.distance_to(enemigo_objetivo.global_position)
		if distancia <= rango_ataque:
			if _cooldown_ataque_restante <= 0.0:
				_cambiar_estado("attack")
			else:
				_cambiar_estado("idle")
			return

	# 5. En reposo sin enemigos en rango
	_cambiar_estado("idle")


## Cambia de animación asignando la textura y número de frames correspondiente
func _cambiar_estado(nuevo_estado: String) -> void:
	if estado_actual == nuevo_estado:
		return

	if not TEXTURAS.has(nuevo_estado):
		return

	estado_actual = nuevo_estado
	var datos: Dictionary = TEXTURAS[nuevo_estado]

	if nuevo_estado == "attack":
		dano_aplicado_en_este_ataque = false

	if sprite:
		if texturas_cargadas.has(nuevo_estado):
			sprite.texture = texturas_cargadas[nuevo_estado]
		else:
			sprite.texture = load(datos["ruta"])

		sprite.hframes = datos.get("hframes", 1)
		sprite.vframes = datos.get("vframes", 1)
		sprite.offset = datos.get("offset", Vector2(0, -18))
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.frame = 0

	if animation_player and animation_player.has_animation(nuevo_estado):
		animation_player.play(nuevo_estado)


## Posiciones dinámicas de la punta del báculo por fotograma de ataque (locales al Sprite/Visual)
const PUNTAS_BACULO_ATAQUE: Array[Vector2] = [
	Vector2(6.0, -26.0),   # Frame 0
	Vector2(8.0, -23.0),   # Frame 1
	Vector2(13.0, -22.0),  # Frame 2
	Vector2(13.0, -22.0),  # Frame 3
	Vector2(14.0, -22.0),  # Frame 4
	Vector2(-30.0, -31.0), # Frame 5 (báculo levantado hacia atrás)
	Vector2(23.0, -24.0),  # Frame 6 (estocada y lanzamiento de rayo)
	Vector2(11.0, -26.0),  # Frame 7
	Vector2(7.0, -26.0)    # Frame 8
]


## Métodos de disparo y control del Rayo de Energía (Ataque a Distancia)
func _obtener_origen_rayo_local() -> Vector2:
	var flip_x: float = visual.scale.x if visual else 1.0
	if estado_actual == "attack" and sprite:
		var frm: int = clampi(sprite.frame, 0, PUNTAS_BACULO_ATAQUE.size() - 1)
		var p_local = PUNTAS_BACULO_ATAQUE[frm]
		return Vector2(p_local.x * flip_x, p_local.y)

	if punto_baculo:
		return punto_baculo.position * Vector2(flip_x, 1.0)
	return Vector2(16.0 * flip_x, -26.0)


func _obtener_destino_rayo_local() -> Vector2:
	if enemigo_objetivo and is_instance_valid(enemigo_objetivo):
		# Apuntar al centro del cuerpo del enemigo
		var pos_global_enemigo = enemigo_objetivo.global_position + Vector2(0, -12)
		return to_local(pos_global_enemigo)

	# Si no hay objetivo, disparar hacia el frente
	var dir_x = visual.scale.x if visual else 1.0
	return _obtener_origen_rayo_local() + Vector2(dir_x * rango_ataque, 0)


func _actualizar_geometria_rayo() -> void:
	if not rayo_visual:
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
		rayo_visual.modulate = Color(1.3, 1.6, 1.3, 1.0) # Brillo lumínico HDR verde neón


func _ocultar_rayo() -> void:
	_rayo_activo = false
	if rayo_visual:
		rayo_visual.visible = false


func _activar_hitbox_melee() -> void:
	_disparar_rayo()


func _desactivar_hitbox_melee() -> void:
	_ocultar_rayo()


func _impactar_golpe() -> void:
	if dano_aplicado_en_este_ataque:
		return

	if enemigo_objetivo and is_instance_valid(enemigo_objetivo):
		var dist := global_position.distance_to(enemigo_objetivo.global_position)
		if dist <= rango_ataque + 30.0:
			if enemigo_objetivo.has_method("recibir_dano"):
				enemigo_objetivo.recibir_dano(dano_ataque)
			elif enemigo_objetivo.has_method("take_damage"):
				enemigo_objetivo.take_damage(dano_ataque)

			print("[AuraPrueba] ¡Rayo de báculo impactó a %s causando %.1f de daño de energía a distancia (dist: %.1f px)!" % [
				enemigo_objetivo.name,
				dano_ataque,
				dist
			])
			dano_aplicado_en_este_ataque = true
	else:
		print("[AuraPrueba] Rayo de báculo disparado al aire.")


func _on_hitbox_melee_body_entered(_body: Node2D) -> void:
	pass


func _on_animation_finished(anim_name: StringName) -> void:
	if anim_name == &"attack":
		_ocultar_rayo()
		_cooldown_ataque_restante = tiempo_recuperacion_ataque
		estado_actual = "" # Permitir volver a evaluar estado
		_determinar_estado_animacion()
	elif anim_name == &"curar":
		estado_actual = "" # Completó la curación, regresar a idle/move según corresponda
		_determinar_estado_animacion()


func _actualizar_objetivo_enemigo() -> void:
	if not sensor_enemigos:
		return
	var cuerpos = sensor_enemigos.get_overlapping_bodies()
	enemigo_objetivo = null
	var dist_min: float = 999999.0

	for c in cuerpos:
		if c != self and c.is_in_group("enemigos"):
			var d := global_position.distance_to(c.global_position)
			if d < dist_min:
				dist_min = d
				enemigo_objetivo = c


func _actualizar_overlay_info() -> void:
	if not info_label:
		return

	var enemigo_str: String = "Ninguno"
	if enemigo_objetivo and is_instance_valid(enemigo_objetivo):
		var dist := global_position.distance_to(enemigo_objetivo.global_position)
		enemigo_str = "%s (%.1f px)" % [enemigo_objetivo.name, dist]

	var cd_curar_str := "LISTA" if _cooldown_curacion_restante <= 0.0 else "%.1fs" % _cooldown_curacion_restante

	info_label.text = (
		"=== BANCO DE PRUEBAS: HEROÍNA AURA ===\n" +
		"Estado Actual: %s\n" % estado_actual.to_upper() +
		"Salud de Aura: %.0f / %.0f HP\n" % [vida_actual, vida_maxima] +
		"Habilidad Curación [E]: %s\n" % cd_curar_str +
		"Tipo de Ataque: RAYO DE ENERGÍA A DISTANCIA\n" +
		"Velocidad: (%.1f, %.1f)\n" % [velocity.x, velocity.y] +
		"Enemigo detectado: %s\n" % enemigo_str +
		"Orientación X: %.1f\n" % (visual.scale.x if visual else 1.0) +
		"\n[CONTROLES]\n" +
		"- WASD / Flechas: Mover a Aura\n" +
		"- E: Habilidad de Curación (Animación + Aura verde con partículas)\n" +
		"- Espacio / J: Disparar Rayo con Báculo\n" +
		"- Detección en rango (<=180 px): Disparo automático"
	)
