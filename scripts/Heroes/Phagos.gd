class_name HeroePhagos
extends "res://scripts/Heroe.gd"

## ==============================================================================
## Phagos.gd (Héroe Tanque Defensor - Integración con Spritesheets 48x48)
## ==============================================================================
## Gestiona:
## 1. Animaciones basadas en Spritesheets pixel art 48x48:
##    - "idle": 14 frames (Phagos assets Idle)
##    - "move": 8 frames (Phagos caminar)
##    - "attack": 6 frames (Phagos ataque / embestida con escudo)
## 2. Regla estricta de combate celular: Phagos sólo ataca cuando está 100% de pie
##    e inmóvil en el lecho vascular (sin orden de marcha activa y con velocidad cero).
## 3. Movimiento táctico gobernado por NavigationAgent2D con selección por interfaz.
## 4. Habilidad Insignia "Escudo Fagocítico" (Tecla [W] o icono en HUD):
##    - Despliega una bio-burbuja translúcida protectora con escala y pulso celular.
##    - Absorbe daño y mitiga ataques para proteger a los aliados y al propio Phagos.
## ==============================================================================

# --- CONSTANTES DE HOJAS DE SPRITES 48x48 ---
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

# --- REFERENCIAS A NODOS ---
@onready var visual: Node2D = get_node_or_null("Visual")
@onready var sprite: Sprite2D = get_node_or_null("Visual/Sprite2D")
@onready var animation_player: AnimationPlayer = get_node_or_null("AnimationPlayer")
@onready var escudo_nodo: Node2D = get_node_or_null("Visual/EscudoVisual")
@onready var escudo_sprite: Sprite2D = get_node_or_null("Visual/EscudoVisual/EscudoSprite")
@onready var hitbox_melee: Area2D = get_node_or_null("HitboxMelee")
@onready var sensor_enemigos: Area2D = get_node_or_null("SensorEnemigos")

# --- VARIABLES DE ESTADO Y CONTROL INTERNO ---
var texturas_cargadas: Dictionary = {}
var estado_actual_anim: String = ""
var atacando: bool = false
var _tween_escudo: Tween = null
var dano_aplicado_en_este_ataque: bool = false


func _ready() -> void:
	id_heroe = "macrofago"
	nombre_heroe = "Phagos"
	rol_heroe = "Tanque Defensor"
	nombre_habilidad = "Escudo Fagocítico"

	duracion_escudo_phagos = 5.0
	tiempo_recarga_habilidad = 10.0
	tiempo_entre_ataques = 0.65
	alcance_cuerpo_a_cuerpo = 52.0
	alcance_distancia = 0.0

	super._ready()

	# Configuración de nitidez pixel art
	if sprite != null:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if escudo_sprite != null:
		escudo_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		escudo_sprite.modulate = Color(0.3, 0.8, 1.2, 0.0)

	if escudo_nodo != null:
		escudo_nodo.visible = false

	# Desactivamos monitoring en el hitbox de melee para evitar impactos accidentales fuera de tiempo
	if hitbox_melee != null:
		hitbox_melee.monitoring = false

	_precargar_texturas()

	# Escala base 1.5x para el contenedor visual
	if visual != null:
		visual.scale = Vector2(1.5, 1.5)

	if animation_player != null:
		animation_player.animation_finished.connect(_al_terminar_animacion)

	_cambiar_estado_sprite("idle")


func _physics_process(delta: float) -> void:
	var esta_totalmente_inmovil: bool = (not esta_moviendose) and velocity.is_zero_approx()

	# Sincronización continua de la bio-burbuja del Escudo Fagocítico
	if escudo_activo and temporizador_escudo > 0.0:
		if escudo_nodo != null and not escudo_nodo.visible:
			escudo_nodo.visible = true
		if escudo_nodo != null and escudo_sprite != null:
			var pulso: float = 1.15 + sin(Time.get_ticks_msec() * 0.007) * 0.04
			escudo_nodo.scale = Vector2(pulso, pulso)
			escudo_sprite.modulate.a = 0.35 + sin(Time.get_ticks_msec() * 0.005) * 0.04
	elif not escudo_activo:
		if escudo_nodo != null and escudo_nodo.visible and (_tween_escudo == null or not _tween_escudo.is_valid()):
			escudo_nodo.visible = false

	if not esta_totalmente_inmovil:
		# PRIORIDAD EXCLUSIVA: LOCOMOCIÓN
		# Si el jugador ordena moverse, la orden cancela inmediatamente el ataque en curso.
		# Se descuenta una breve penalización táctica (0.35s) para que no tarde mucho en volver a atacar.
		if atacando:
			atacando = false
			temporizador_ataque = minf(tiempo_entre_ataques, 0.35)

		listo_para_atacar = false

		if abs(velocity.x) > 0.01:
			orientar_personaje(velocity.x < 0.0)

		reproducir_caminata()
	else:
		# ESTANDO TOTALMENTE INMÓVIL EN EL SUELO:
		if not atacando:
			if enemigo_objetivo != null and is_instance_valid(enemigo_objetivo) and not enemigo_objetivo.is_queued_for_deletion():
				var dir_x: float = enemigo_objetivo.global_position.x - global_position.x
				if abs(dir_x) > 0.1:
					orientar_personaje(dir_x < 0.0)
			reproducir_idle()

	super._physics_process(delta)


## Sobrescritura de la rutina de combate: sólo procesa temporizador y ataca estando 100% inmóvil
func procesar_estado_combate(delta: float) -> void:
	var esta_totalmente_inmovil: bool = (not esta_moviendose) and velocity.is_zero_approx()

	if not esta_totalmente_inmovil:
		listo_para_atacar = false
		return

	if temporizador_ataque > 0.0:
		temporizador_ataque -= delta
		if temporizador_ataque <= 0.0:
			temporizador_ataque = 0.0
			listo_para_atacar = true
	else:
		listo_para_atacar = true

	# Solo ataca si tiene un enemigo vivo dentro de su alcance cuerpo a cuerpo
	if listo_para_atacar and not atacando and enemigo_objetivo != null and is_instance_valid(enemigo_objetivo) and not enemigo_objetivo.is_queued_for_deletion():
		var dist: float = global_position.distance_to(enemigo_objetivo.global_position)
		if dist <= alcance_cuerpo_a_cuerpo:
			ejecutar_ataque_a_objetivo(enemigo_objetivo)


## Ejecución de ataque cuerpo a cuerpo (embestida / golpe de escudo)
func ejecutar_ataque_a_objetivo(objetivo: CharacterBody2D) -> bool:
	var esta_totalmente_inmovil: bool = (not esta_moviendose) and velocity.is_zero_approx()
	if not esta_totalmente_inmovil or not listo_para_atacar or atacando:
		return false

	if objetivo == null or not is_instance_valid(objetivo) or objetivo.is_queued_for_deletion():
		return false

	# Orientar hacia el enemigo
	var dir_x: float = objetivo.global_position.x - global_position.x
	if abs(dir_x) > 0.1:
		orientar_personaje(dir_x < 0.0)

	atacando = true
	dano_aplicado_en_este_ataque = false
	_cambiar_estado_sprite("attack")

	# El impacto del golpe de escudo ocurre en el ápice de la embestida (0.16s)
	# Si el jugador cancela el movimiento antes del ápice, no se aplica daño gratuito
	var objetivo_ref: CharacterBody2D = objetivo
	var temporizador_impacto = get_tree().create_timer(0.16)
	temporizador_impacto.timeout.connect(func():
		if atacando and not dano_aplicado_en_este_ataque and objetivo_ref != null and is_instance_valid(objetivo_ref) and not objetivo_ref.is_queued_for_deletion():
			if objetivo_ref.has_method("recibir_dano"):
				objetivo_ref.recibir_dano(poder_ataque)
				dano_aplicado_en_este_ataque = true
				aplicar_robo_de_vida(poder_ataque)
				ataque_ejecutado.emit(poder_ataque, global_position)
	)

	# Se consume el tiempo de cadencia/enfriamiento del ataque
	temporizador_ataque = tiempo_entre_ataques
	listo_para_atacar = false
	return true


## Orden de movimiento táctico:
## Si Phagos está en mitad de su embestida con escudo y recibe una orden de marcha, se cancela el golpe de inmediato
## y se consume el tiempo de cadencia (temporizador_ataque) para que cuente como acción ejecutada.
func ordenar_movimiento_a(nuevo_destino: Vector2) -> void:
	if atacando:
		atacando = false
		temporizador_ataque = minf(tiempo_entre_ataques, 0.35)
		listo_para_atacar = false

	super.ordenar_movimiento_a(nuevo_destino)


# ==============================================================================
# HABILIDAD ACTIVA: ESCUDO FAGOCÍTICO
# ==============================================================================
func activar_habilidad() -> bool:
	if vida_actual <= 0.0:
		return false
	if not habilidad_lista:
		return false

	habilidad_lista = false
	ejecutar_habilidad_phagos()
	habilidad_activada.emit("Escudo Fagocítico", duracion_escudo_phagos)
	return true


func ejecutar_habilidad_phagos() -> void:
	escudo_activo = true
	temporizador_escudo = duracion_escudo_phagos
	tiempo_recarga_actual = duracion_escudo_phagos + tiempo_recarga_habilidad

	_desplegar_efecto_visual_escudo()
	print("[Phagos] ¡Escudo Fagocítico desplegado! Protección activa por %.1fs" % duracion_escudo_phagos)


func _desplegar_efecto_visual_escudo() -> void:
	if escudo_nodo == null or escudo_sprite == null:
		return

	if _tween_escudo and _tween_escudo.is_valid():
		_tween_escudo.kill()

	escudo_nodo.visible = true
	escudo_nodo.scale = Vector2(0.7, 0.7)
	escudo_sprite.modulate = Color(0.2, 0.75, 1.3, 0.0)

	_tween_escudo = create_tween()
	_tween_escudo.set_parallel(true)
	_tween_escudo.tween_property(escudo_nodo, "scale", Vector2(1.22, 1.22), 0.22)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_escudo.tween_property(escudo_sprite, "modulate", Color(0.25, 0.8, 1.25, 0.45), 0.2)
	_tween_escudo.chain().tween_property(escudo_nodo, "scale", Vector2(1.15, 1.15), 0.18)
	_tween_escudo.parallel().tween_property(escudo_sprite, "modulate:a", 0.35, 0.18)


func desactivar_escudo() -> void:
	escudo_activo = false
	if escudo_nodo and escudo_sprite:
		if _tween_escudo and _tween_escudo.is_valid():
			_tween_escudo.kill()
		_tween_escudo = create_tween()
		_tween_escudo.set_parallel(true)
		_tween_escudo.tween_property(escudo_nodo, "scale", Vector2(1.35, 1.35), 0.2)
		_tween_escudo.tween_property(escudo_sprite, "modulate:a", 0.0, 0.2)
		_tween_escudo.chain().tween_callback(func():
			if escudo_nodo:
				escudo_nodo.visible = false
		)


# ==============================================================================
# GESTIÓN DE ANIMACIONES Y SPRITESHEETS
# ==============================================================================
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
		sprite.offset = Vector2(0, -18)
		sprite.frame = 0

	if animation_player != null and animation_player.has_animation(nuevo_estado):
		animation_player.play(nuevo_estado)


func _al_terminar_animacion(nombre_anim: StringName) -> void:
	if nombre_anim == &"attack":
		atacando = false
		if esta_moviendose or not velocity.is_zero_approx():
			reproducir_caminata()
		else:
			reproducir_idle()


func orientar_personaje(mirar_izquierda: bool) -> void:
	var signo: float = -1.5 if mirar_izquierda else 1.5
	if visual != null:
		visual.scale.x = signo
		visual.scale.y = 1.5
	if hitbox_melee != null:
		hitbox_melee.position.x = absf(hitbox_melee.position.x) * (1.0 if not mirar_izquierda else -1.0)


func _precargar_texturas() -> void:
	for nombre in TEXTURAS:
		var ruta: String = TEXTURAS[nombre]["ruta"]
		if ResourceLoader.exists(ruta):
			texturas_cargadas[nombre] = load(ruta)
