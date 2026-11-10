class_name PhagosPrueba
extends CharacterBody2D

## =============================================================================
## PhagosPrueba.gd (Banco de Pruebas de Animaciones, Combate y Escudo Fagocítico)
##
## Gestiona:
## 1. Sprite2D único intercambiando texturas de hoja de sprites y hframes:
##    - "idle": 14 fotogramas (Phagos assets Idle)
##    - "move": 8 fotogramas (Phagos caminar)
##    - "attack": 6 fotogramas (Phagos ataque con embestida/golpe de escudo)
## 2. AnimationPlayer para reproducir idle, move y attack con tamaño celda 48x48.
## 3. Combate automático cuerpo a cuerpo: al acercarse al enemigo (rango melee <= 48px)
##    y detenerse, Phagos ataca automáticamente aplicando daño con su hitbox.
## 4. Movimiento con WASD / Flechas direccionales con volteo horizontal (flip).
## 5. Activación de Habilidad Característica con la Tecla "W":
##    - Escudo Fagocítico con regeneración pasiva de bloques.
##    - Indicador visual translúcido y sutil (alfa suave ~0.35-0.40) para no tapar al héroe.
## =============================================================================

# --- CONSTANTES DE CONFIGURACIÓN DE SPRITESHEETS 48x48 ---
const TEXTURAS: Dictionary = {
	"idle": {
		"ruta": "res://Assets/Heroes/Phagos/Secuencias_48x48/Phagos assets Idle/spritesheet.png",
		"hframes": 14
	},
	"move": {
		"ruta": "res://Assets/Heroes/Phagos/Secuencias_48x48/Phagos caminar/spritesheet.png",
		"hframes": 8
	},
	"attack": {
		"ruta": "res://Assets/Heroes/Phagos/Secuencias_48x48/Phagos ataque/spritesheet.png",
		"hframes": 6
	}
}

# --- PARÁMETROS CONFIGURABLES ---
@export_group("Movimiento y Rangos")
@export var velocidad_movimiento: float = 110.0
@export var rango_ataque_melee: float = 48.0
@export var dano_ataque: float = 24.0
@export var tiempo_recuperacion_ataque: float = 0.3 ## Pausa tras el golpe antes de reiniciar otro ciclo

@export_group("Escudo Fagocítico")
@export var duracion_escudo: float = 4.0
@export var tiempo_recarga_escudo: float = 6.0
@export var bloques_regenerados_por_seg: float = 25.0

# --- REFERENCIAS A NODOS ---
@onready var visual: Node2D = $Visual
@onready var sprite: Sprite2D = $Visual/Sprite2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var escudo_visual: Node2D = $Visual/EscudoVisual
@onready var escudo_sprite: Sprite2D = $Visual/EscudoVisual/EscudoSprite
@onready var hitbox_melee: Area2D = get_node_or_null("HitboxMelee")
@onready var sensor_enemigos: Area2D = get_node_or_null("SensorEnemigos")
@onready var info_label: Label = get_node_or_null("HUDPrueba/InfoOverlay")

# --- ESTADO INTERNO ---
var estado_actual: String = ""
var texturas_cargadas: Dictionary = {}
var escudo_activo: bool = false
var tiempo_escudo_restante: float = 0.0
var cooldown_escudo_restante: float = 0.0
var bloques_escudo_actual: float = 0.0
var bloques_escudo_maximo: float = 100.0
var _tween_escudo: Tween = null
var enemigo_objetivo: Node2D = null
var dano_aplicado_en_este_ataque: bool = false
var _cooldown_ataque_restante: float = 0.0


func _ready() -> void:
	# Asegurar filtro Nearest Neighbor en sprites para nitidez de Pixel Art estricta
	if sprite:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if escudo_sprite:
		escudo_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		# Inicialmente invisible con tinte azul cian translúcido
		escudo_sprite.modulate = Color(0.3, 0.8, 1.2, 0.0)
	if escudo_visual:
		escudo_visual.visible = false

	_precargar_texturas()
	_desactivar_hitbox_melee()

	if animation_player:
		animation_player.animation_finished.connect(_on_animation_finished)

	_cambiar_estado("idle")


func _physics_process(delta: float) -> void:
	if _cooldown_ataque_restante > 0.0:
		_cooldown_ataque_restante = maxf(0.0, _cooldown_ataque_restante - delta)

	_procesar_timers_escudo(delta)
	_procesar_movimiento()
	_actualizar_objetivo_enemigo()
	_determinar_estado_animacion()
	_actualizar_overlay_info()


## Precarga los Texture2D para rendimiento óptimo
func _precargar_texturas() -> void:
	for nombre in TEXTURAS:
		var ruta: String = TEXTURAS[nombre]["ruta"]
		if ResourceLoader.exists(ruta):
			texturas_cargadas[nombre] = load(ruta)
		else:
			push_warning("[PhagosPrueba] No se encontró la textura: " + ruta)


## Control por teclado: WASD / Flechas para movimiento y "W" para escudo fagocítico
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		# Activación de habilidad con tecla W
		if event.keycode == KEY_W:
			activar_escudo_fagocitico()
		elif event.keycode == KEY_SPACE or event.keycode == KEY_J:
			# Golpe forzado manual
			if estado_actual != "attack":
				_cambiar_estado("attack")


## Procesa el desplazamiento 2D
func _procesar_movimiento() -> void:
	var direccion := Vector2.ZERO

	if Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D):
		direccion.x += 1.0
	if Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A):
		direccion.x -= 1.0
	if Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S):
		direccion.y += 1.0
	if Input.is_action_pressed("ui_up"):
		direccion.y -= 1.0

	direccion = direccion.normalized()
	velocity = direccion * velocidad_movimiento
	move_and_slide()

	# Orientación visual de Phagos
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


## Activa el Escudo Fagocítico translúcido con regeneración
func activar_escudo_fagocitico() -> void:
	if cooldown_escudo_restante > 0.0:
		return # En recarga

	escudo_activo = true
	tiempo_escudo_restante = duracion_escudo
	cooldown_escudo_restante = duracion_escudo + tiempo_recarga_escudo
	bloques_escudo_actual = bloques_escudo_maximo

	_desplegar_efecto_visual_escudo()


## Despliega el efecto visual translúcido del escudo (alfa sutil ~0.35 para máxima legibilidad)
func _desplegar_efecto_visual_escudo() -> void:
	if not escudo_visual or not escudo_sprite:
		return

	if _tween_escudo and _tween_escudo.is_valid():
		_tween_escudo.kill()

	escudo_visual.visible = true
	escudo_visual.scale = Vector2(0.7, 0.7)
	# Transparencia inicial
	escudo_sprite.modulate = Color(0.2, 0.75, 1.3, 0.0)

	_tween_escudo = create_tween()
	_tween_escudo.set_parallel(true)
	# Despliegue elástico suave hacia un alfa translúcido de 0.45 en el pico
	_tween_escudo.tween_property(escudo_visual, "scale", Vector2(1.22, 1.22), 0.22)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_escudo.tween_property(escudo_sprite, "modulate", Color(0.25, 0.8, 1.25, 0.45), 0.2)

	# Asentar en escala 1.15 y reposar con alfa translúcido constante de 0.35
	_tween_escudo.chain().tween_property(escudo_visual, "scale", Vector2(1.15, 1.15), 0.18)
	_tween_escudo.parallel().tween_property(escudo_sprite, "modulate:a", 0.35, 0.18)


## Gestiona temporizadores y regeneración de bloques
func _procesar_timers_escudo(delta: float) -> void:
	if cooldown_escudo_restante > 0.0:
		cooldown_escudo_restante = maxf(0.0, cooldown_escudo_restante - delta)

	if escudo_activo:
		tiempo_escudo_restante = maxf(0.0, tiempo_escudo_restante - delta)
		# Regeneración pasiva de bloques durante la activación
		bloques_escudo_actual = minf(bloques_escudo_maximo, bloques_escudo_actual + bloques_regenerados_por_seg * delta)

		# Pulsación translúcida muy sutil
		if escudo_visual and escudo_visual.visible:
			var pulso: float = 1.15 + sin(Time.get_ticks_msec() * 0.007) * 0.04
			escudo_visual.scale = Vector2(pulso, pulso)
			# Fluctuación de alfa sutil entre 0.30 y 0.38
			escudo_sprite.modulate.a = 0.34 + sin(Time.get_ticks_msec() * 0.005) * 0.04

		if tiempo_escudo_restante <= 0.0:
			desactivar_escudo()


## Desactiva suavemente el escudo al concluir la duración
func desactivar_escudo() -> void:
	escudo_activo = false
	if escudo_visual and escudo_sprite:
		if _tween_escudo and _tween_escudo.is_valid():
			_tween_escudo.kill()
		_tween_escudo = create_tween()
		_tween_escudo.set_parallel(true)
		_tween_escudo.tween_property(escudo_visual, "scale", Vector2(1.35, 1.35), 0.2)
		_tween_escudo.tween_property(escudo_sprite, "modulate:a", 0.0, 0.2)
		_tween_escudo.chain().tween_callback(func():
			if escudo_visual:
				escudo_visual.visible = false
		)


## Determina qué animación reproducir: movimiento, ataque melee al estar cerca, o idle
func _determinar_estado_animacion() -> void:
	# 1. Si se está moviendo, siempre tiene prioridad la animación de movimiento
	if not velocity.is_zero_approx():
		_cambiar_estado("move")
		return

	# 2. Si se está reproduciendo el ataque, dejar que complete su ciclo
	if estado_actual == "attack":
		return

	# 3. Si está quieto y cerca del enemigo (rango melee), ataca con cadencia de tanque
	if enemigo_objetivo and is_instance_valid(enemigo_objetivo):
		var distancia := global_position.distance_to(enemigo_objetivo.global_position)
		if distancia <= rango_ataque_melee:
			if _cooldown_ataque_restante <= 0.0:
				_cambiar_estado("attack")
			else:
				_cambiar_estado("idle")
			return

	# 4. En reposo sin enemigos en rango de combate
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

		sprite.hframes = datos["hframes"]
		sprite.vframes = 1
		sprite.frame = 0

	if animation_player and animation_player.has_animation(nuevo_estado):
		animation_player.play(nuevo_estado)


## Métodos llamados por pistas de AnimationPlayer durante "attack"
func _activar_hitbox_melee() -> void:
	if hitbox_melee:
		hitbox_melee.monitoring = true


func _desactivar_hitbox_melee() -> void:
	if hitbox_melee:
		hitbox_melee.monitoring = false


func _impactar_golpe_escudo() -> void:
	if dano_aplicado_en_este_ataque:
		return

	# Daño directo al objetivo en rango melee
	if enemigo_objetivo and is_instance_valid(enemigo_objetivo):
		var dist := global_position.distance_to(enemigo_objetivo.global_position)
		if dist <= rango_ataque_melee + 16.0:
			if enemigo_objetivo.has_method("recibir_dano"):
				enemigo_objetivo.recibir_dano(dano_ataque)
			elif enemigo_objetivo.has_method("take_damage"):
				enemigo_objetivo.take_damage(dano_ataque)
			dano_aplicado_en_este_ataque = true


func _on_hitbox_melee_body_entered(body: Node2D) -> void:
	if not dano_aplicado_en_este_ataque and body != self and body.is_in_group("enemigos"):
		if body.has_method("recibir_dano"):
			body.recibir_dano(dano_ataque)
		elif body.has_method("take_damage"):
			body.take_damage(dano_ataque)
		dano_aplicado_en_este_ataque = true


func _on_animation_finished(anim_name: StringName) -> void:
	if anim_name == &"attack":
		_desactivar_hitbox_melee()
		_cooldown_ataque_restante = tiempo_recuperacion_ataque
		estado_actual = "" # Permitir volver a evaluar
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

	var estado_escudo_txt: String = "LISTO (Presiona 'W')"
	if escudo_activo:
		estado_escudo_txt = "ACTIVO (%.1fs) | Bloques: %.0f/%.0f (Translúcido)" % [tiempo_escudo_restante, bloques_escudo_actual, bloques_escudo_maximo]
	elif cooldown_escudo_restante > 0.0:
		estado_escudo_txt = "RECARGANDO (%.1fs)" % cooldown_escudo_restante

	var dist_txt: String = "Sin enemigo cercano"
	if enemigo_objetivo and is_instance_valid(enemigo_objetivo):
		var d := global_position.distance_to(enemigo_objetivo.global_position)
		var en_rango: String = " [¡EN RANGO MELEE!]" if d <= rango_ataque_melee else ""
		dist_txt = "%.1f px%s" % [d, en_rango]

	info_label.text = "=== BANCO DE PRUEBAS: PHAGOS (TANQUE) ===\n"
	info_label.text += "• Estado / Animación: %s\n" % estado_actual.to_upper()
	info_label.text += "• Distancia al maniquí: %s\n" % dist_txt
	info_label.text += "• Escudo Fagocítico [Tecla W]: %s\n" % estado_escudo_txt
	info_label.text += "• Controles: Flechas o WASD para mover | W: Escudo | Espacio/J: Ataque manual\n"
	info_label.text += "• Ataque Melee: Automático al acercarse a <= %.0f px y detenerse" % rango_ataque_melee
