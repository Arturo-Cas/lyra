class_name LyraPruebaArco
extends CharacterBody2D

## =============================================================================
## LyraPruebaArco.gd (Banco de Pruebas de Animaciones y Combate)
##
## Gestiona:
## 1. Sprite2D único intercambiando texturas, hframes y frame dinámicamente.
## 2. AnimationPlayer con idle, walk, attack_ranged y attack_melee.
## 3. Disparo de proyectil y activación de hitbox de daga por eventos sincronizados.
## 4. Mutación biológica con ShaderMaterial (efecto wobble/gelatina al transicionar).
## 5. Movimiento con WASD / Flechas y cambio automático entre combate melee / rango
##    según la proximidad de enemigos cuando Lyra está quieta.
## 6. Aura aditiva bioluminiscente para Lyra Desatada con pulsación suave.
## =============================================================================

# --- CONSTANTES DE CONFIGURACIÓN DE SPRITESHEETS ---
const TEXTURAS: Dictionary = {
	"idle": {
		"ruta": "res://sprites/Heroes/LyraChibi/Secuencias_48x48/Idle/spritesheet.png",
		"hframes": 22
	},
	"walk": {
		"ruta": "res://sprites/Heroes/LyraChibi/Secuencias_48x48/Walk/spritesheet.png",
		"hframes": 15
	},
	"transformacion_arco": {
		"ruta": "res://sprites/Heroes/LyraChibi/Transformacion_Combate/spritesheet_transformacion.png",
		"hframes": 7
	},
	"transformacion_daga": {
		"ruta": "res://sprites/Heroes/LyraChibi/Transformacion_Combate/spritesheet_transformacion.png",
		"hframes": 7
	},
	"attack_ranged": {
		"ruta": "res://sprites/Heroes/LyraChibi/SecuenciaAtaqueArco_48x48/secuencia_ataque_arco_sheet.png",
		"hframes": 7
	},
	"attack_melee": {
		"ruta": "res://sprites/Heroes/LyraChibi/Secuencias_48x48/Attack_Dagger/spritesheet.png",
		"hframes": 7
	},
	# --- MODO LYRA DESATADA ---
	"desatada_idle": {
		"ruta": "res://sprites/Heroes/LyraChibi/Lyra desatada morado Idle/spritesheet.png",
		"hframes": 11
	},
	"desatada_run": {
		"ruta": "res://sprites/Heroes/LyraChibi/Lyra desatada morado correr/spritesheet.png",
		"hframes": 6
	},
	"desatada_attack_ranged": {
		"ruta": "res://sprites/Heroes/LyraChibi/Lyra desatada morado arco/spritesheet.png",
		"hframes": 39
	},
	"desatada_attack_melee": {
		"ruta": "res://sprites/Heroes/LyraChibi/Lyra desatada morado daga/spritesheet.png",
		"hframes": 20
	}
}

# --- RECURSOS PRECARGADOS ---
const ESCENA_PROYECTIL = preload("res://escenas/ProyectilOrganico.tscn")
const SHADER_AURA_ORGANICA = preload("res://shaders/aura_organica.gdshader")

# --- PARÁMETROS CONFIGURABLES ---
@export_group("Movimiento y Rangos")
@export var velocidad_movimiento: float = 120.0
@export var rango_cuerpo_a_cuerpo: float = 50.0
@export var rango_distancia: float = 200.0

# --- REFERENCIAS A NODOS ---
@onready var visual: Node2D = $Visual
@onready var sprite: Sprite2D = $Visual/Sprite2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var punto_disparo: Marker2D = $PuntoDisparo
@onready var hitbox_melee: Area2D = $HitboxMelee
@onready var sensor_enemigos: Area2D = $SensorEnemigos

# --- ESTADO INTERNO ---
@export_group("Modo Desatada (Prueba)")
@export var modo_desatada: bool = true ## Activa el conjunto de animaciones y comportamiento de Lyra Desatada
@export var es_desatada: bool = true ## Controla si el aura aditiva brillante está activa

var material_aura: ShaderMaterial = null ## ShaderMaterial con halo bioluminiscente
var estado_actual: String = ""
var texturas_cargadas: Dictionary = {}
var info_label: Label = null
var enemigo_objetivo: Node2D = null
var ataque_siguiente: String = "" # Buffer para encadenar el ataque tras transformarse

# Señal para conectar el fin de animación de forma limpia
func _ready() -> void:
	# Asegurar filtro Nearest Neighbor en el Sprite para nitidez de Pixel Art perfecta
	if sprite:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_inicializar_shader_aura()
	_precargar_texturas()
	_desactivar_hitbox_melee()

	if animation_player:
		animation_player.animation_finished.connect(_on_animation_finished)

	# Configurar estado inicial según modo
	if modo_desatada:
		_cambiar_estado("desatada_idle")
	else:
		_cambiar_estado("idle")

	# Si se ejecuta como escena principal (F6 autónomo)
	if get_parent() == get_tree().root:
		_configurar_entorno_prueba_aislado()


func _physics_process(_delta: float) -> void:
	_procesar_movimiento()
	_actualizar_objetivo_enemigo()
	_determinar_estado_animacion()
	_actualizar_aura_material()
	_actualizar_overlay_info()


## Precarga los Texture2D para evitar micro-tirones al cambiar de hoja
func _precargar_texturas() -> void:
	for nombre in TEXTURAS:
		var ruta: String = TEXTURAS[nombre]["ruta"]
		if ResourceLoader.exists(ruta):
			texturas_cargadas[nombre] = load(ruta)
		else:
			push_warning("[LyraPrueba] No se encontró el recurso: " + ruta)


## Maneja el control directo del personaje mediante WASD o flechas
func _procesar_movimiento() -> void:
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

	# Orientación visual basada en movimiento o en el enemigo si está detenida
	if direccion.x != 0.0:
		_ajustar_orientacion(signf(direccion.x))
	elif enemigo_objetivo and is_instance_valid(enemigo_objetivo) and velocity.is_zero_approx():
		_orientar_hacia_enemigo()


## Voltea horizontalmente el contenedor Visual y los marcadores
func _ajustar_orientacion(signo: float) -> void:
	if visual:
		visual.scale.x = signo
	if punto_disparo:
		punto_disparo.position.x = absf(punto_disparo.position.x) * signo
	if hitbox_melee:
		hitbox_melee.position.x = absf(hitbox_melee.position.x) * signo


## Asegura que Lyra gire y mire de frente hacia el objetivo enemigo
func _orientar_hacia_enemigo() -> void:
	var enemigo = enemigo_objetivo
	if enemigo and is_instance_valid(enemigo):
		if enemigo.global_position.x < global_position.x:
			_ajustar_orientacion(-1.0)
		else:
			_ajustar_orientacion(1.0)


## Control directo por teclado para alternar modo desatado y aura con tecla F (o Espacio / T)
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F or event.keycode == KEY_SPACE or event.keycode == KEY_T:
			alternar_modo_desatada()


## Alterna en tiempo de ejecución entre Lyra Base y Lyra Desatada
func alternar_modo_desatada() -> void:
	modo_desatada = not modo_desatada
	es_desatada = modo_desatada
	ataque_siguiente = ""
	estado_actual = "" # Forzar refresco
	_determinar_estado_animacion()


## Determina qué animación debe reproducirse según movimiento y distancias
func _determinar_estado_animacion() -> void:
	# -------------------------------------------------------------------------
	# 1. MODO LYRA DESATADA
	# -------------------------------------------------------------------------
	if modo_desatada:
		# Si se está moviendo: animación de correr desatada
		if not velocity.is_zero_approx():
			_cambiar_estado("desatada_run")
			return

		# Si está detenida: comprobar objetivo enemigo
		if enemigo_objetivo and is_instance_valid(enemigo_objetivo):
			_orientar_hacia_enemigo()
			var distancia := global_position.distance_to(enemigo_objetivo.global_position)

			if distancia <= rango_cuerpo_a_cuerpo:
				# Respaldo previsto para desatada_attack_melee
				_cambiar_estado("desatada_attack_melee")
			elif distancia <= rango_distancia:
				# Ataque a distancia con arco 2 desatada
				_cambiar_estado("desatada_attack_ranged")
			else:
				_cambiar_estado("desatada_idle")
		else:
			_cambiar_estado("desatada_idle")
		return

	# -------------------------------------------------------------------------
	# 2. MODO LYRA BASE
	# -------------------------------------------------------------------------
	# Si está en movimiento, cancela cualquier transformación pendiente y reproduce walk
	if not velocity.is_zero_approx():
		ataque_siguiente = ""
		_cambiar_estado("walk")
		return

	# Si actualmente se está ejecutando alguna animación de transformación como puente, mantener enfoque y dejar que concluya
	if estado_actual in ["transformacion_arco", "transformacion_daga"]:
		_orientar_hacia_enemigo()
		return

	# Si está completamente detenida:
	if enemigo_objetivo and is_instance_valid(enemigo_objetivo):
		# Cambio instantáneo de dirección hacia el enemigo al detenerse
		_orientar_hacia_enemigo()

		var distancia := global_position.distance_to(enemigo_objetivo.global_position)
		var ataque_objetivo: String = ""

		if distancia <= rango_cuerpo_a_cuerpo:
			ataque_objetivo = "attack_melee"
		elif distancia <= rango_distancia:
			ataque_objetivo = "attack_ranged"

		if ataque_objetivo != "":
			# Si viene desde reposo (idle) o caminata (walk), reproducir la transformación correspondiente:
			# Arco: anticipación relámpago casi instantánea.
			# Daga: preparación más marcada con peso.
			if estado_actual in ["idle", "walk"]:
				ataque_siguiente = ataque_objetivo
				if ataque_objetivo == "attack_ranged":
					_cambiar_estado("transformacion_arco")
				else:
					_cambiar_estado("transformacion_daga")
			elif estado_actual in ["attack_melee", "attack_ranged"]:
				# Ya está en combate; si cambió de rango (ej. melee <-> ranged), actualiza ataque
				_cambiar_estado(ataque_objetivo)
		else:
			ataque_siguiente = ""
			_cambiar_estado("idle")
	else:
		ataque_siguiente = ""
		_cambiar_estado("idle")


## Callback al terminar cualquier animación del AnimationPlayer
func _on_animation_finished(anim_name: StringName) -> void:
	# Conexión fluida e inmediata: al culminar la transición respectiva, pasar al ataque
	if anim_name in [&"transformacion_arco", &"transformacion_daga", &"transformacion_combate"]:
		if ataque_siguiente != "" and velocity.is_zero_approx() and enemigo_objetivo and is_instance_valid(enemigo_objetivo):
			var prox_ataque: String = ataque_siguiente
			ataque_siguiente = ""
			_orientar_hacia_enemigo()
			_cambiar_estado(prox_ataque)
		else:
			ataque_siguiente = ""
			_determinar_estado_animacion()


## Aplica el cambio dinámico de Sprite2D y reproduce la animación limpia sin shader
func _cambiar_estado(nuevo_estado: String) -> void:
	if estado_actual == nuevo_estado:
		return

	estado_actual = nuevo_estado

	# Antes de reproducir cualquier ataque o transformación, fijar la mirada al enemigo
	if nuevo_estado in ["attack_ranged", "attack_melee", "transformacion_arco", "transformacion_daga", "desatada_attack_ranged", "desatada_attack_melee"]:
		_orientar_hacia_enemigo()

	# Configurar textura y hframes correspondientes en el Sprite2D principal
	if texturas_cargadas.has(nuevo_estado):
		sprite.texture = texturas_cargadas[nuevo_estado]
		sprite.hframes = TEXTURAS[nuevo_estado]["hframes"]
		sprite.vframes = 1
		sprite.frame = 0

	# Ajuste dinámico de offset según el cell size de la animación para mantener el centro/pie alineado
	if nuevo_estado in ["desatada_attack_ranged", "desatada_attack_melee"]:
		# Celda de 128x80 con anclaje de pie en (56, 66)
		sprite.offset = Vector2(-8, -26)
	elif nuevo_estado.begins_with("desatada_"):
		# Celda de 48x48 con anclaje de pie en (24, 45)
		sprite.offset = Vector2(0, -17)
	else:
		if nuevo_estado == "attack_melee":
			sprite.offset = Vector2(0, -10)
		elif nuevo_estado == "attack_ranged":
			sprite.offset = Vector2(0, -14)
		else:
			sprite.offset = Vector2(0, -17)



	# Reproducir animación
	if animation_player.has_animation(nuevo_estado):
		animation_player.play(nuevo_estado)


## Prepara el ShaderMaterial con el shader de aura y flama de energía orgánica azul eléctrico
func _inicializar_shader_aura() -> void:
	if SHADER_AURA_ORGANICA:
		material_aura = ShaderMaterial.new()
		material_aura.shader = SHADER_AURA_ORGANICA
		material_aura.set_shader_parameter("color_flama_centro", Color(0.1, 0.6, 1.4, 0.95)) # Azul eléctrico / cian neón saturado
		material_aura.set_shader_parameter("color_flama_borde", Color(0.02, 0.2, 0.8, 0.0))   # Azul profundo disipado
		material_aura.set_shader_parameter("multiplicador_brillo", 2.0)
		material_aura.set_shader_parameter("velocidad_ascenso", 3.5)
		material_aura.set_shader_parameter("velocidad_turbulencia", 4.2)
		material_aura.set_shader_parameter("escala_ruido", 14.0)
		material_aura.set_shader_parameter("distancia_desborde", 7.5)


## Asigna o retira el ShaderMaterial del Sprite2D principal según el modo desatado
func _actualizar_aura_material() -> void:
	if not sprite:
		return

	# El shader de aura solo está activo cuando es_desatada es true
	var debe_tener_aura: bool = es_desatada and estado_actual.begins_with("desatada_")

	if debe_tener_aura:
		if sprite.material != material_aura:
			sprite.material = material_aura
	else:
		if sprite.material != null:
			sprite.material = null


## Localiza el enemigo más cercano dentro del sensor de detección
func _actualizar_objetivo_enemigo() -> void:
	enemigo_objetivo = null
	if not sensor_enemigos:
		return

	var cuerpos: Array = sensor_enemigos.get_overlapping_bodies()
	var menor_distancia: float = INF

	for cuerpo in cuerpos:
		if cuerpo == self:
			continue
		# Comprobar si es un enemigo o está en el grupo de enemigos
		if cuerpo.is_in_group("enemigos") or cuerpo.name.begins_with("Enemigo"):
			var d := global_position.distance_to(cuerpo.global_position)
			if d < menor_distancia:
				menor_distancia = d
				enemigo_objetivo = cuerpo


# ==============================================================================
# EVENTOS DE ANIMACIÓN (Llamados por pistas de método en AnimationPlayer)
# ==============================================================================

## Llamado en el evento de disparo de attack_ranged / desatada_attack_ranged
func emitir_disparo_rango() -> void:
	if ESCENA_PROYECTIL == null:
		return

	var proyectil := ESCENA_PROYECTIL.instantiate()
	var spawn_pos: Vector2 = punto_disparo.global_position if punto_disparo else global_position
	
	# Ajustar posición de salida según el modo: en Lyra Desatada con arco el proyectil sale desde la punta de la flecha
	if estado_actual == "desatada_attack_ranged":
		var flip: float = 1.0 if (visual and visual.scale.x >= 0.0) else -1.0
		spawn_pos = global_position + Vector2(36.0 * flip, -18.0)

	proyectil.global_position = spawn_pos

	var dir_disparo := Vector2(visual.scale.x, 0.0).normalized()
	if enemigo_objetivo and is_instance_valid(enemigo_objetivo):
		dir_disparo = (enemigo_objetivo.global_position - spawn_pos).normalized()

	# Configurar dirección en el proyectil
	if proyectil.has_method("disparar"):
		proyectil.disparar(spawn_pos, dir_disparo, 18.0, false, false, es_desatada, self)
	else:
		proyectil.global_position = spawn_pos
		proyectil.direccion_vuelo = dir_disparo
		proyectil.rotation = dir_disparo.angle()

	get_parent().add_child(proyectil)


## Activa el área de golpe para el corte cuerpo a cuerpo
func activar_hitbox_melee() -> void:
	if hitbox_melee:
		hitbox_melee.monitoring = true
		for col in hitbox_melee.get_children():
			if col is CollisionShape2D:
				col.disabled = false


## Desactiva el área de golpe de la daga
func _desactivar_hitbox_melee() -> void:
	if hitbox_melee:
		hitbox_melee.monitoring = false
		for col in hitbox_melee.get_children():
			if col is CollisionShape2D:
				col.disabled = true


## Conexión de impacto cuerpo a cuerpo contra enemigos
func _on_hitbox_melee_body_entered(body: Node2D) -> void:
	if body == self:
		return
	if body.has_method("recibir_dano"):
		body.recibir_dano(25.0)
	elif body.has_method("take_damage"):
		body.take_damage(25.0)


# ==============================================================================
# ENTORNO AUTÓNOMO PARA PRUEBAS (F6)
# ==============================================================================

func _configurar_entorno_prueba_aislado() -> void:
	var cam := Camera2D.new()
	cam.name = "CamaraPrueba"
	cam.zoom = Vector2(2.8, 2.8)
	add_child(cam)

	var canvas := CanvasLayer.new()
	canvas.name = "HUDPrueba"
	add_child(canvas)

	info_label = Label.new()
	info_label.name = "InfoOverlay"
	info_label.position = Vector2(20, 20)
	info_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.85))
	info_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	info_label.add_theme_constant_override("shadow_offset_x", 1)
	info_label.add_theme_constant_override("shadow_offset_y", 1)
	canvas.add_child(info_label)


func _actualizar_overlay_info() -> void:
	if not info_label:
		return

	var dist_txt: String = "Sin objetivo"
	if enemigo_objetivo and is_instance_valid(enemigo_objetivo):
		var d := global_position.distance_to(enemigo_objetivo.global_position)
		dist_txt = "%.1f px (Maniquí)" % d

	var modo_txt: String = "LYRA DESATADA (Aura Activa)" if es_desatada else "LYRA BASE"

	info_label.text = (
		"=== BANCO DE PRUEBAS DE LYRA (ESTADO: %s) ===\n" % modo_txt +
		"Controles: [WASD / Flechas] Moverse | [F / ESPACIO / T] Alternar Modo Desatada\n\n" +
		"Estado actual: %s\n" % estado_actual.to_upper() +
		"Velocidad: (%.1f, %.1f) | Frame actual: %d / %d | Visual scale.x: %.1f\n" % [velocity.x, velocity.y, sprite.frame, sprite.hframes, visual.scale.x] +
		"Distancia a enemigo: %s\n\n" % dist_txt +
		"Reglas de estado:\n" +
		("  • [DESATADA] Shader de Aura: ACTIVO (Flama azul eléctrico y energía expansiva)\n" +
		 "  • [DESATADA] En movimiento -> DESATADA_RUN (Morado, 6 frames)\n" +
		 "  • [DESATADA] Detenida 50px <= d <= 200px -> DESATADA_ATTACK_RANGED (Arco morado, 39 frames)\n" +
		 "  • [DESATADA] Detenida d < 50px -> DESATADA_ATTACK_MELEE (Daga morada, 20 frames)\n" +
		 "  • [DESATADA] Detenida d > 200px / sin enemigo -> DESATADA_IDLE (Morado, 11 frames)\n" if es_desatada else
		 "  • [BASE] En movimiento -> WALK (15 frames)\n" +
		 "  • [BASE] Detenida d < 50px -> ATTACK_MELEE (Daga, preparación de 0.18s)\n" +
		 "  • [BASE] Detenida 50px <= d <= 200px -> ATTACK_RANGED (Arco, preparación relámpago de 0.04s)\n" +
		 "  • [BASE] Detenida d > 200px / sin enemigo -> IDLE (22 frames)\n")
	)
