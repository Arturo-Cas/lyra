# ==============================================================================
# SCRIPT DE LA HEROÍNA LYRA: Lyra.gd (SISTEMA DE SPRITESHEETS Y SECUENCIAS 48x48)
# ==============================================================================
# Este script gestiona a Lyra en combate celular activo, integrando:
# 1. Animaciones por Spritesheet auténticas (48x48 y 128x80 para desatada):
#    - "idle": 22 fotogramas (LyraChibi Idle)
#    - "walk": 15 fotogramas (LyraChibi Walk)
#    - "transformacion_arco" / "transformacion_daga": 7 fotogramas de mutación
#    - "attack_ranged": 7 fotogramas (Disparo de ballesta/arco orgánico)
#    - "attack_melee": 7 fotogramas (Corte con daga biológica)
#    - "desatada_idle": 11 fotogramas (Lyra Desatada morada)
#    - "desatada_run": 6 fotogramas (Carrera en estado Desatada)
#    - "desatada_attack_ranged": 39 fotogramas (Secuencia magna de arco morado)
#    - "desatada_attack_melee": 20 fotogramas (Secuencia magna de daga morada)
#
# 2. Control Táctico y Navegación (Heredado de Heroe.gd):
#    - Sin movimiento por teclado: responde a clics tácticos y selección por interfaz.
#    - Navegación precisa con NavigationAgent2D en el lecho vascular.
#    - Auto-ataque automático cuando hay patógenos en rango.
#
# 3. Efectos Visuales Especiales:
#    - Shader de Aura Orgánica bioluminiscente al entrar en estado Desatada.
#    - Proyectiles orgánicos guiados y veneno en combate.
# ==============================================================================
extends "res://scripts/Heroe.gd"
# class_name HeroinaLyra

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

# --- REFERENCIAS A NODOS ---
@onready var visual: Node2D = get_node_or_null("Visual")
@onready var sprite: Sprite2D = get_node_or_null("Visual/Sprite2D")
@onready var animation_player: AnimationPlayer = get_node_or_null("AnimationPlayer")
@onready var punto_disparo: Marker2D = get_node_or_null("PuntoDisparo")
@onready var hitbox_melee: Area2D = get_node_or_null("HitboxMelee")
@onready var sensor_enemigos: Area2D = get_node_or_null("SensorEnemigos")

# --- VARIABLES INTERNAS ---
var material_aura: ShaderMaterial = null
var texturas_cargadas: Dictionary = {}
var estado_actual_anim: String = ""
var ataque_siguiente: String = ""


func _ready() -> void:
	# Inicializamos la clase base Heroe.gd (barra de vida, señales, selección táctica)
	super._ready()

	# Forzar filtro Nearest Neighbor para pixel art cristalino
	if sprite != null:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_inicializar_shader_aura()
	_precargar_texturas()
	_desactivar_hitbox_melee()

	if animation_player != null:
		animation_player.animation_finished.connect(_al_terminar_animacion)

	_cambiar_estado_sprite("idle")


func _physics_process(delta: float) -> void:
	# Ejecutamos la lógica táctica de Heroe.gd (navegación por destino, enfriamientos, combate)
	super._physics_process(delta)

	_actualizar_aura_material()


## Precarga los Texture2D para un rendimiento suave
func _precargar_texturas() -> void:
	for nombre in TEXTURAS:
		var ruta: String = TEXTURAS[nombre]["ruta"]
		if ResourceLoader.exists(ruta):
			texturas_cargadas[nombre] = load(ruta)


## Prepara el shader de aura bioluminiscente para Lyra Desatada
func _inicializar_shader_aura() -> void:
	if SHADER_AURA_ORGANICA != null:
		material_aura = ShaderMaterial.new()
		material_aura.shader = SHADER_AURA_ORGANICA
		material_aura.set_shader_parameter("color_flama_centro", Color(0.1, 0.6, 1.4, 0.95))
		material_aura.set_shader_parameter("color_flama_borde", Color(0.02, 0.2, 0.8, 0.0))
		material_aura.set_shader_parameter("multiplicador_brillo", 2.0)
		material_aura.set_shader_parameter("velocidad_ascenso", 3.5)
		material_aura.set_shader_parameter("velocidad_turbulencia", 4.2)
		material_aura.set_shader_parameter("escala_ruido", 14.0)
		material_aura.set_shader_parameter("distancia_desborde", 7.5)


## Asigna o retira el ShaderMaterial del Sprite2D según si Lyra está desatada
func _actualizar_aura_material() -> void:
	if sprite == null:
		return

	var debe_tener_aura: bool = desatada_activa and estado_actual_anim.begins_with("desatada_")
	if debe_tener_aura:
		if sprite.material != material_aura:
			sprite.material = material_aura
	else:
		if sprite.material != null:
			sprite.material = null


## Sobrescritura de orientación: voltea el contenedor Visual y los marcadores
func orientar_personaje(mirar_izquierda: bool) -> void:
	var signo: float = -1.0 if mirar_izquierda else 1.0
	if visual != null:
		visual.scale.x = signo
	if punto_disparo != null:
		punto_disparo.position.x = absf(punto_disparo.position.x) * signo
	if hitbox_melee != null:
		hitbox_melee.position.x = absf(hitbox_melee.position.x) * signo


## Sobrescribe la reproducción de reposo (Idle)
func reproducir_idle() -> void:
	if animation_player == null:
		return
	var anim_idle: String = "desatada_idle" if desatada_activa else "idle"
	var anim_actual: String = animation_player.current_animation
	var ataques_activos: Array = ["desatada_attack_ranged", "desatada_attack_melee", "attack_ranged", "attack_melee", "transformacion_arco", "transformacion_daga"]
	if animation_player.is_playing() and (anim_actual in ataques_activos):
		return
	if anim_actual != anim_idle:
		_cambiar_estado_sprite(anim_idle)


## Sobrescribe la reproducción de caminata (Walk)
func reproducir_caminata() -> void:
	if animation_player == null:
		return
	var anim_walk: String = "desatada_run" if desatada_activa else "walk"
	var anim_actual: String = animation_player.current_animation
	if anim_actual != anim_walk:
		_cambiar_estado_sprite(anim_walk)


## Sobrescribe el disparo de ballesta / arco
func reproducir_animacion_disparo_ballesta() -> void:
	if esta_moviendose or not velocity.is_zero_approx():
		return
	var anim_ataque: String = "desatada_attack_ranged" if desatada_activa else "attack_ranged"
	_cambiar_estado_sprite(anim_ataque)


## Sobrescribe el ataque con daga cuerpo a cuerpo
func reproducir_animacion_ataque_daga() -> void:
	if esta_moviendose or not velocity.is_zero_approx():
		return
	var anim_ataque: String = "desatada_attack_melee" if desatada_activa else "attack_melee"
	_cambiar_estado_sprite(anim_ataque)


## Cambia la hoja de sprites, ajusta hframes, offsets y arranca la animación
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
		sprite.frame = 0

		# Ajuste de compensación de offset según el tamaño de celda:
		if nuevo_estado in ["desatada_attack_ranged", "desatada_attack_melee"]:
			sprite.offset = Vector2(-8, -26)
		elif nuevo_estado.begins_with("desatada_"):
			sprite.offset = Vector2(0, -17)
		elif nuevo_estado == "attack_melee":
			sprite.offset = Vector2(0, -10)
		elif nuevo_estado == "attack_ranged":
			sprite.offset = Vector2(0, -14)
		else:
			sprite.offset = Vector2(0, -17)

	if animation_player != null and animation_player.has_animation(nuevo_estado):
		animation_player.play(nuevo_estado)


## Fin de animación: volver a idle o caminata según estado físico
func _al_terminar_animacion(nombre_anim: StringName) -> void:
	if nombre_anim in [&"attack_ranged", &"attack_melee", &"desatada_attack_ranged", &"desatada_attack_melee"]:
		if esta_moviendose or not velocity.is_zero_approx():
			cambiar_modo_combate(ModoCombate.REPOSO)
			reproducir_caminata()
		else:
			var sigue_con_blanco: bool = (enemigo_objetivo != null and is_instance_valid(enemigo_objetivo) and not enemigo_objetivo.is_queued_for_deletion())
			if not sigue_con_blanco:
				cambiar_modo_combate(ModoCombate.REPOSO)
			reproducir_idle()


## Métodos disparados por pistas de animación de AnimationPlayer
func emitir_disparo_rango() -> void:
	if ESCENA_PROYECTIL == null:
		return

	var instancia_proyectil = ESCENA_PROYECTIL.instantiate()
	var spawn_pos: Vector2 = punto_disparo.global_position if punto_disparo != null else global_position

	if estado_actual_anim == "desatada_attack_ranged":
		var flip: float = 1.0 if (visual != null and visual.scale.x >= 0.0) else -1.0
		spawn_pos = global_position + Vector2(36.0 * flip, -18.0)

	instancia_proyectil.global_position = spawn_pos

	var dir_disparo := Vector2(visual.scale.x if visual != null else 1.0, 0.0).normalized()
	if enemigo_objetivo != null and is_instance_valid(enemigo_objetivo):
		dir_disparo = (enemigo_objetivo.global_position - spawn_pos).normalized()

	if instancia_proyectil.has_method("disparar"):
		instancia_proyectil.disparar(spawn_pos, dir_disparo, poder_ataque, false, false, desatada_activa, self)
	else:
		instancia_proyectil.global_position = spawn_pos
		instancia_proyectil.direccion_vuelo = dir_disparo
		instancia_proyectil.rotation = dir_disparo.angle()

	var contenedor = get_parent()
	if contenedor != null:
		contenedor.add_child(instancia_proyectil)
	else:
		get_tree().current_scene.add_child(instancia_proyectil)


func activar_hitbox_melee() -> void:
	if hitbox_melee != null:
		hitbox_melee.monitoring = true
		for col in hitbox_melee.get_children():
			if col is CollisionShape2D:
				col.disabled = false


func _desactivar_hitbox_melee() -> void:
	if hitbox_melee != null:
		hitbox_melee.monitoring = false
		for col in hitbox_melee.get_children():
			if col is CollisionShape2D:
				col.disabled = true


func _on_hitbox_melee_body_entered(body: Node2D) -> void:
	if body == self:
		return
	if body.is_in_group("enemigos"):
		if body.has_method("recibir_dano"):
			body.recibir_dano(poder_ataque)
		elif body.has_method("take_damage"):
			body.take_damage(poder_ataque)

		aplicar_robo_de_vida(poder_ataque)

		if desatada_activa and body.has_method("aplicar_veneno"):
			body.aplicar_veneno(20.0, 3.5)


## Activación de la habilidad Desatada (UI o Tecla / Botón)
func ejecutar_habilidad_desatada() -> void:
	super.ejecutar_habilidad_desatada()
	if esta_moviendose:
		_cambiar_estado_sprite("desatada_run")
	else:
		_cambiar_estado_sprite("desatada_idle")


## Desactivación de la habilidad Desatada
func desactivar_desatada() -> void:
	super.desactivar_desatada()
	if esta_moviendose:
		_cambiar_estado_sprite("walk")
	else:
		_cambiar_estado_sprite("idle")
