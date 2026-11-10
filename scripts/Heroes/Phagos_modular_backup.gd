# ==============================================================================
# SCRIPT DEL HÉROE TANQUE MODULAR ARTICULADO: Phagos.gd (CHIBI 48x48)
# ==============================================================================
# Este script gestiona a Phagos en combate celular activo, heredando de Heroe.gd.
#
# Arquitectura y Correcciones Implementadas:
# 1. Doble Sistema de Escudos (Mano Físico vs Habilidad Biológica Activa):
#    - Escudo de Mano Físico ('EscudoMano' / 'escudo_mano.png'):
#      Broquel metálico gris con gema roja rubí empuñado en 'SlotEscudo'.
#      Permanece visible en reposo ('idle'), caminata ('walk') y asesta la embestida
#      en el ataque básico ('golpe_escudo').
#    - Escudo Biológico Activo ('EscudoBio' / 'escudo_bio.png'):
#      Burbuja celular translúcida envolvente (48x48) con canal alfa de 0.55 real.
#      Oculta por defecto ('visible = false'). Solo se despliega dinámicamente con
#      animación de membrana al activar la habilidad defensiva ('ejecutar_habilidad_phagos()')
#      durante un tiempo equilibrado y táctico (5.0 s) y con cooldown estratégico (10.0 s).
#      Ninguna animación del AnimationPlayer (idle/walk/ataque) puede ocultarlo mientras
#      la habilidad siga activa.
#
# 2. Extremidades Inferiores Articuladas (Fin del Deslizamiento / Patinaje):
#    - Incorporación de 'PiernaDelantera' y 'PiernaTrasera' con pivote esférico superior
#      bajo las cuencas del torso 'CuerpoCadera'.
#    - Ciclo de marcha fluido y alternado en 'walk' sincronizado con el balanceo
#      vertical ('bobbing') del torso y la cabeza para un paso firme y con peso celular.
#
# 3. Orientación Simétrica sin Salto en el Eje X (Ataque de Retorno):
#    - El contenedor 'Visual' compensa matemáticamente su desplazamiento al voltear:
#      * Mirando a la derecha: scale.x = +1.5, position.x = -36.0 (Centro = 0.0)
#      * Mirando a la izquierda: scale.x = -1.5, position.x = +36.0 (Centro = 0.0)
#    - Elimina por completo el salto horizontal de 72px al girar o atacar a un enemigo
#      a sus espaldas.
# ==============================================================================
extends "res://scripts/Heroe.gd"
# class_name HeroePhagos

## Factor multiplicador de escala para destacar a Phagos en el mapa arterial (1.5x uniforme).
const ESCALA_BASE: float = 1.5

## Anclaje central de la cuadrícula nativa 48x48 (Centro X = 24.0, Base pies Y = 42.0).
## Al multiplicarse por ESCALA_BASE (24.0 * 1.5), genera el desplazamiento simétrico exacto de 36.0 px.
const PIVOTE_CANVAS_X: float = 24.0
const PIVOTE_CANVAS_Y: float = 42.0

# --- REFERENCIAS A NODOS MODULARES Y VISUALES ---
@onready var visual: Node2D = get_node_or_null("Visual")
@onready var animation_player: AnimationPlayer = get_node_or_null("AnimationPlayer")

# Piezas anatómicas modulares de torso y cabeza
@onready var cuerpo_cadera: Sprite2D = get_node_or_null("Visual/CuerpoCadera")
@onready var cuerpo_ataque: Sprite2D = get_node_or_null("Visual/CuerpoAtaque")
@onready var cabeza_armadura: Sprite2D = get_node_or_null("Visual/CabezaArmadura")

# Extremidades inferiores articuladas (paso alternado anti-patinaje)
@onready var pierna_delantera: Sprite2D = get_node_or_null("Visual/PiernaDelantera")
@onready var pierna_trasera: Sprite2D = get_node_or_null("Visual/PiernaTrasera")

# Slot de brazo/puño de combate (viewer izquierdo)
@onready var slot_arma_phagos: Node2D = get_node_or_null("Visual/SlotArma")
@onready var brazo_idle_phagos: Sprite2D = get_node_or_null("Visual/SlotArma/BrazoIdle")
@onready var brazo_golpe_phagos: Sprite2D = get_node_or_null("Visual/SlotArma/BrazoGolpe")

# Slot de escudo físico de mano (broquel de combate con gema roja)
@onready var slot_escudo_phagos: Node2D = get_node_or_null("Visual/SlotEscudo")
@onready var escudo_mano_sprite: Sprite2D = get_node_or_null("Visual/SlotEscudo/EscudoMano")

# Escudo biológico celular activo (burbuja translúcida 48x48 para habilidad activa)
@onready var escudo_bio_sprite: Sprite2D = get_node_or_null("Visual/EscudoBio")

## Bandera que indica si se está ejecutando activamente la animación del golpe de escudo
var _atacando_con_escudo: bool = false

## Referencia al Tween activo de transición de la bio-membrana para evitar colisiones entre animaciones
var _tween_escudo: Tween = null


func _ready() -> void:
	# Configuración de identidad y rol del héroe tanque:
	id_heroe = "phagos"
	nombre_heroe = "Phagos"
	rol_heroe = "Tanque Defensor"
	nombre_habilidad = "Escudo Fagocítico"
	
	# Duración equilibrada del escudo defensivo biológico para fines tácticos (5.0 s):
	# Proporciona una ventana de absorción y mitigación suficiente sin romper la dificultad.
	duracion_escudo_phagos = 5.0
	
	# Balance de dificultad: tiempo de reutilización (cooldown) amplio de 10.0 s.
	# Obliga al jugador a reservar el escudo para momentos estratégicos de alta presión.
	tiempo_recarga_habilidad = 10.0
	alcance_cuerpo_a_cuerpo = 50.0
	alcance_distancia = 0.0

	# Inicialización del héroe base (configuración de atributos, barras y señales):
	super._ready()
	
	# Aseguramos la orientación inicial simétrica mirando hacia la derecha:
	orientar_personaje(false)
	
	# Configuramos la postura de guardia inicial con el escudo de mano listo:
	establecer_postura_guardia()
	
	# Ocultamos el escudo vectorial circular predeterminado si existe para dar protagonismo a la membrana bio:
	if escudo_visual != null:
		escudo_visual.visible = false
	
	# Ocultamos la burbuja celular bio por defecto (solo activa durante la habilidad insignia):
	if escudo_bio_sprite != null:
		escudo_bio_sprite.visible = false
		escudo_bio_sprite.modulate = Color(1.0, 1.0, 1.0, 0.0)
	
	# Iniciamos en animación idle si el AnimationPlayer está disponible:
	if animation_player != null and animation_player.has_animation("idle"):
		animation_player.play("idle")


func _physics_process(delta: float) -> void:
	# Procesamos movimiento, inmovilidad táctica y cooldowns del héroe base:
	super._physics_process(delta)
	
	# Sincronización continua de seguridad: mientras la habilidad del escudo esté activa,
	# garantizamos que el sprite del escudo biológico permanezca visible y activo con su opacidad,
	# previniendo que cualquier cambio de estado o interrupción externa lo oculte prematuramente:
	if escudo_activo and temporizador_escudo > 0.0:
		if escudo_bio_sprite != null and not escudo_bio_sprite.visible:
			escudo_bio_sprite.visible = true
			escudo_bio_sprite.modulate.a = 0.55
	
	# Orientación visual simétrica según el movimiento horizontal:
	actualizar_orientacion_visual()
	
	# Control de locomoción (idle / walk) con paso articulado:
	actualizar_animacion_locomocion()


# ==============================================================================
# ORIENTACIÓN SIMÉTRICA DEL PERSONAJE: orientar_personaje(mirar_izquierda: bool)
# ==============================================================================
# Qué hace:
# Invierte la dirección horizontal del contenedor 'Visual' manteniendo su centro
# geométrico exactamente fijado en X = 0.0 relativo al CharacterBody2D.
#
# Para qué sirve en el contexto del juego:
# Elimina el salto / teletransporte en el eje X cuando Phagos cambia de dirección
# o ataca de espaldas al enemigo.
#
# Cómo funciona:
# - El canvas nativo mide 48px de ancho, con su centro en X = 24.0.
# - Escalado a 1.5x, el desplazamiento de compensación es 24.0 * 1.5 = 36.0 píxeles.
# - Mirando a la DERECHA:
#   * visual.scale.x = +1.5
#   * visual.position.x = -36.0
#   * Centro en coordenadas globales: -36.0 + (24.0 * 1.5) = 0.0.
# - Mirando a la IZQUIERDA:
#   * visual.scale.x = -1.5
#   * visual.position.x = +36.0
#   * Centro en coordenadas globales: +36.0 + (24.0 * -1.5) = 0.0.
# El personaje permanece estrictamente en su posición en ambos sentidos.
func orientar_personaje(mirar_izquierda: bool) -> void:
	if visual == null:
		return
		
	if mirar_izquierda:
		visual.scale.x = -ESCALA_BASE
		visual.position.x = PIVOTE_CANVAS_X * ESCALA_BASE # +36.0
	else:
		visual.scale.x = ESCALA_BASE
		visual.position.x = -PIVOTE_CANVAS_X * ESCALA_BASE # -36.0


# ==============================================================================
# ACTUALIZACIÓN DE ORIENTACIÓN: actualizar_orientacion_visual()
# ==============================================================================
# Qué hace: Detecta la componente horizontal de la velocidad y orienta simétricamente.
func actualizar_orientacion_visual() -> void:
	if velocity.x > 5.0:
		orientar_personaje(false)
	elif velocity.x < -5.0:
		orientar_personaje(true)


# ==============================================================================
# CONTROL DE ANIMACIONES DE LOCOMOCIÓN: actualizar_animacion_locomocion()
# ==============================================================================
# Qué hace: Conmuta entre 'walk' e 'idle' cuando no está ejecutando un golpe de escudo.
# Para qué sirve: Reproducir el ciclo de zancadas articuladas de las piernas al moverse.
func actualizar_animacion_locomocion() -> void:
	if animation_player == null or _atacando_con_escudo:
		return
		
	var se_mueve: bool = esta_moviendose and velocity.length() > 5.0
	
	if se_mueve:
		if animation_player.current_animation != "walk":
			animation_player.play("walk")
	else:
		if animation_player.current_animation != "idle" and not _atacando_con_escudo:
			animation_player.play("idle")


# ==============================================================================
# POSTURA DE GUARDIA POR DEFECTO: establecer_postura_guardia()
# ==============================================================================
# Qué hace: Configura la visibilidad y posición de las piezas para reposo y combate base.
#
# Lógica de los Escudos:
# - 'EscudoMano' (físico): visible = true (permanece siempre listo en su brazo).
# - 'EscudoBio' (burbuja translúcida): visible = false (oculto hasta activar la habilidad).
func establecer_postura_guardia() -> void:
	if cuerpo_cadera != null:
		cuerpo_cadera.visible = true
	if cuerpo_ataque != null:
		cuerpo_ataque.visible = false
	if cabeza_armadura != null:
		cabeza_armadura.position = Vector2(18, 4)
		
	# Piernas articuladas en posición neutra de apoyo:
	if pierna_delantera != null:
		pierna_delantera.visible = true
		pierna_delantera.position = Vector2(19, 35)
		pierna_delantera.rotation = 0.0
	if pierna_trasera != null:
		pierna_trasera.visible = true
		pierna_trasera.position = Vector2(30, 35)
		pierna_trasera.rotation = 0.0
		
	# Brazo derecho en descanso:
	if brazo_idle_phagos != null:
		brazo_idle_phagos.visible = true
	if brazo_golpe_phagos != null:
		brazo_golpe_phagos.visible = false
		
	# Escudo físico de mano siempre presente:
	if escudo_mano_sprite != null:
		escudo_mano_sprite.visible = true
		
	# Burbuja celular activa apagada por defecto:
	if escudo_bio_sprite != null and not escudo_activo:
		escudo_bio_sprite.visible = false


# ==============================================================================
# ACCIÓN OFENSIVA DE PHAGOS: ejecutar_ataque_a_objetivo(objetivo)
# ==============================================================================
# Qué hace:
# Ejecuta el ataque básico de Phagos con su broquel de mano (shield bash).
#
# Corrección del Salto en Eje X:
# Calcula la dirección relativa del objetivo y llama a 'orientar_personaje()',
# asegurando que si el enemigo está detrás, Phagos gire sobre su propio eje
# sin sufrir ningún desplazamiento o teletransporte horizontal.
func ejecutar_ataque_a_objetivo(objetivo: CharacterBody2D) -> bool:
	if not listo_para_atacar or esta_moviendose or velocity != Vector2.ZERO:
		return false

	if objetivo == null or not is_instance_valid(objetivo) or objetivo.is_queued_for_deletion():
		return false

	# Orientar simétricamente hacia el enemigo sin salto en X:
	var dir_x: float = objetivo.global_position.x - global_position.x
	if dir_x < -2.0:
		orientar_personaje(true)
	elif dir_x > 2.0:
		orientar_personaje(false)

	# Reproducir la animación de golpe de escudo físico:
	reproducir_animacion_golpe_escudo()

	# Infligir daño al objetivo:
	if objetivo.has_method("recibir_dano"):
		objetivo.recibir_dano(poder_ataque)

	# Emitir señal de evento de ataque:
	ataque_ejecutado.emit(poder_ataque, global_position)

	# Reiniciar enfriamiento de ataque:
	temporizador_ataque = tiempo_entre_ataques
	listo_para_atacar = false

	return true


# ==============================================================================
# ANIMACIÓN DE GOLPE DE ESCUDO: reproducir_animacion_golpe_escudo()
# ==============================================================================
# Qué hace: Activa la animación 'golpe_escudo' en AnimationPlayer o temporiza la embestida.
func reproducir_animacion_golpe_escudo() -> void:
	_atacando_con_escudo = true
	
	if animation_player != null and animation_player.has_animation("golpe_escudo"):
		animation_player.stop()
		animation_player.play("golpe_escudo")
		if not animation_player.animation_finished.is_connected(_al_terminar_animacion_ataque):
			animation_player.animation_finished.connect(_al_terminar_animacion_ataque, CONNECT_ONE_SHOT)
	else:
		# Fallback por Tween si faltara la animación:
		if cuerpo_cadera != null:
			cuerpo_cadera.visible = false
		if cuerpo_ataque != null:
			cuerpo_ataque.visible = true
		if pierna_delantera != null:
			pierna_delantera.visible = false
		if pierna_trasera != null:
			pierna_trasera.visible = false
		if brazo_idle_phagos != null:
			brazo_idle_phagos.visible = false
		if brazo_golpe_phagos != null:
			brazo_golpe_phagos.visible = true
			
		var tween: Tween = create_tween()
		if slot_escudo_phagos != null:
			tween.tween_property(slot_escudo_phagos, "position", Vector2(43, 19), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tween.tween_property(slot_escudo_phagos, "position", Vector2(36, 16), 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_callback(Callable(self, "_finalizar_ataque_respaldo"))


func _al_terminar_animacion_ataque(nombre_anim: StringName) -> void:
	if nombre_anim == &"golpe_escudo":
		_atacando_con_escudo = false
		establecer_postura_guardia()
		if animation_player != null and animation_player.has_animation("idle"):
			animation_player.play("idle")


func _finalizar_ataque_respaldo() -> void:
	_atacando_con_escudo = false
	establecer_postura_guardia()
	if animation_player != null and animation_player.has_animation("idle"):
		animation_player.play("idle")


# ==============================================================================
# HABILIDAD ESPECIAL INSIGNIA (ESCUDO BIOLÓGICO): ejecutar_habilidad_phagos()
# ==============================================================================
# Qué hace:
# Activa el escudo bio-membrana celular protector de Phagos (reducción de daño activa).
#
# Comportamiento Dinámico:
# Despliega la burbuja azul celular envolvente ('EscudoBio') que rodea por completo
# al personaje, con una suave interpolación bioelástica (Tween) de opacidad y escala.
func ejecutar_efecto_habilidad() -> void:
	ejecutar_habilidad_phagos()


func ejecutar_habilidad_phagos() -> void:
	# Cancelamos cualquier animación de desvanecimiento previa si estuviera en curso:
	if _tween_escudo != null and _tween_escudo.is_valid():
		_tween_escudo.kill()

	# Ejecutamos la lógica de mitigación del 60% de daño en Heroe.gd:
	super.ejecutar_habilidad_phagos()
	
	# Aseguramos que el vector Line2D quede invisible para lucir la burbuja pixel-art:
	if escudo_visual != null:
		escudo_visual.visible = false
	
	# Desplegamos la burbuja celular bio ('EscudoBio'):
	if escudo_bio_sprite != null:
		escudo_bio_sprite.visible = true
		escudo_bio_sprite.modulate = Color(1.0, 1.0, 1.0, 0.0)
		escudo_bio_sprite.scale = Vector2(1.05, 1.05)
		
		_tween_escudo = create_tween().set_parallel(true)
		# Transición hacia transparencia real (alfa 0.55): la burbuja es translúcida y Phagos se ve claramente dentro
		_tween_escudo.tween_property(escudo_bio_sprite, "modulate:a", 0.55, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		# Expansión elástica protectora:
		_tween_escudo.tween_property(escudo_bio_sprite, "scale", Vector2(1.22, 1.22), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ==============================================================================
# DESACTIVACIÓN DEL ESCUDO BIOLÓGICO: desactivar_escudo_phagos()
# ==============================================================================
# Qué hace:
# Concluye el efecto de la habilidad defensiva especial al expirar su duración.
#
# Comportamiento Dinámico:
# Desvanece la burbuja bio ('EscudoBio') suavemente a opacidad cero y la oculta
# por completo ('visible = false'), regresando al estado normal con el escudo físico.
func desactivar_escudo_phagos() -> void:
	# Cancelamos cualquier animación previa:
	if _tween_escudo != null and _tween_escudo.is_valid():
		_tween_escudo.kill()

	super.desactivar_escudo_phagos()
	
	if escudo_bio_sprite != null:
		_tween_escudo = create_tween().set_parallel(true)
		# Desvanecimiento y contracción suave de la bio-membrana:
		_tween_escudo.tween_property(escudo_bio_sprite, "modulate:a", 0.0, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_tween_escudo.tween_property(escudo_bio_sprite, "scale", Vector2(1.05, 1.05), 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		# Ocultamiento final al disiparse por completo:
		_tween_escudo.chain().tween_callback(func():
			if is_instance_valid(escudo_bio_sprite):
				escudo_bio_sprite.visible = false
		)
