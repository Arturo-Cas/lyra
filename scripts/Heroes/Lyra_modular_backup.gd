# ==============================================================================
# SCRIPT DE LA HEROÍNA MODULAR ARTICULADA: Lyra.gd (CHIBI 48x48)
# ==============================================================================
# Este script gestiona a Lyra en combate celular activo, heredando de Heroe.gd.
#
# Incorpora:
# 1. Estructura anatómica modular articulada Chibi (48x48) en perspectiva tres cuartos
#    con escala uniforme y estricta (1.5x) y orientación frontal nativa (mirando a la derecha):
#    - 'res://sprites/Heroes/LyraChibi/PiezasPerfil/' (reposo y caminata articulada con piernas independientes)
#    - 'res://sprites/Heroes/LyraChibi/PiezasCombate/' (combate normalizado a altura 38px idéntica)
#
#    Jerarquía de capas en contenedor Visual:
#    - CapaTrasera (Sprite2D, Z = 0): manto celular posterior
#      * Reposo: capa_idle.png (offset [15, 21])
#      * Caminata: capa_walk.png (offset [10, 21])
#      * Combate: capa_combate.png (offset [1, 17])
#    - PiernaIzq (Sprite2D, Z = 1): extremidad posterior en sombra (pierna lejana)
#      * pierna_sombra.png (offset relativo [-3, -1] con anclaje de cadera en [26, 33])
#      * Visible únicamente en idle y walk; oculta en ataques para usar cuerpo_combate.
#    - PiernaDer (Sprite2D, Z = 1): extremidad frontal base (pierna cercana)
#      * pierna_base.png (offset relativo [-3, -1] con anclaje de cadera en [26, 33])
#      * Visible únicamente en idle y walk; oculta en ataques para usar cuerpo_combate.
#    - CuerpoCadera (Sprite2D, Z = 2): torso y cadera con cuenca articular
#      * Reposo/Caminata: torso_cadera.png (offset [22, 21], cuenca articular cubre los fémures)
#      * Combate: cuerpo_combate.png (offset [9, 19], postura completa en guardia baja)
#    - SlotArma (Node2D, Z = 3): pivote articular en el hombro (24, 20 en reposo / 33, 21 en combate)
#      * BrazoIdle: extremidad en reposo / integrada al torso.
#      * BrazoBallesta: brazo_combate_ballesta.png (offset relativo [-1, -5]).
#      * BrazoDaga: brazo_combate_daga.png (offset relativo [-1, -4]).
#      * PuntoDisparo: Marker2D balístico en la boca de la ballesta ([22, 4]).
#    - CapuchaRostro (Sprite2D, Z = 4): capucha y rostro vigilante con ojos bioluminiscentes
#      * Reposo/Caminata: capucha_idle.png (offset [13, 3])
#      * Combate: capucha_combate.png (offset [15, 3])
#
# 2. Normalización de Escala Estricta (Fin del contraste de tamaño):
#    - El contenedor 'Visual' y todos los sprites mantienen una escala uniforme y estricta
#      (Vector2(1, 1) en sprites individuales, factor 1.5x en Visual) en todas las animaciones:
#      'idle', 'walk', 'attack_ranged' y 'attack_melee', eliminando deformaciones abruptas.
#
# 3. Caminata Articulada con Piernas Separadas:
#    - En 'walk', PiernaDer y PiernaIzq oscilan en contrafase como un péndulo de pasos natural
#      alrededor del anclaje de cadera (26, 33), acompañadas de un suave balanceo vertical (*bobbing*)
#      del torso (CuerpoCadera), capucha y capa.
#
# 4. Orientación Frontal Estricta según la Velocidad:
#    - La orientación horizontal (scale.x) se rige estrictamente por el signo de velocity.x:
#      * velocity.x > 0 -> scale.x = +1.5 (mirando al frente a la derecha).
#      * velocity.x < 0 -> scale.x = -1.5 (mirando al frente a la izquierda).
#      * En el primerísimo frame de orden de movimiento, se orienta con el vector inicial al destino.
# ==============================================================================
extends "res://scripts/Heroe.gd"
# class_name HeroinaLyra

## Factor multiplicador de escala para destacar a Lyra en el mapa arterial (1.5x uniforme).
const ESCALA_BASE: float = 1.5

## Anclaje central de la cuadrícula nativa 48x48 (Centro X = 24.0, Base pies Y = 42.0).
const PIVOTE_CANVAS_X: float = 24.0
const PIVOTE_CANVAS_Y: float = 42.0

# --- CONSTANTES DE TEXTURAS: MODO NORMAL VS MODO DESATADA ---
# Piezas modulares exclusivas para la habilidad activa "Desatada" (48x48 nativo):
const RUTA_DESATADA_PIEZAS: String = "res://sprites/Heroes/LyraChibi/Desatada/Piezas/"
const TEX_DESATADA_CAPA: Texture2D = preload("res://sprites/Heroes/LyraChibi/Desatada/Piezas/capa_trasera.png")
const TEX_DESATADA_CUERPO: Texture2D = preload("res://sprites/Heroes/LyraChibi/Desatada/Piezas/cuerpo_combate.png")
const TEX_DESATADA_CAPUCHA: Texture2D = preload("res://sprites/Heroes/LyraChibi/Desatada/Piezas/capucha_rostro.png")
const TEX_DESATADA_BRAZO_IDLE: Texture2D = preload("res://sprites/Heroes/LyraChibi/Desatada/Piezas/brazo_idle.png")
const TEX_DESATADA_BRAZO_RANGO: Texture2D = preload("res://sprites/Heroes/LyraChibi/Desatada/Piezas/brazo_rango.png")
const TEX_DESATADA_BRAZO_MELEE: Texture2D = preload("res://sprites/Heroes/LyraChibi/Desatada/Piezas/brazo_melee.png")
const TEX_DESATADA_PIERNA_DELANTERA: Texture2D = preload("res://sprites/Heroes/LyraChibi/Desatada/Piezas/desatada_pierna_delantera.png")
const TEX_DESATADA_PIERNA_TRASERA: Texture2D = preload("res://sprites/Heroes/LyraChibi/Desatada/Piezas/desatada_pierna_trasera.png")

# Texturas base del estado normal para restauración idéntica al expirar la habilidad:
const TEX_NORMAL_CAPA_IDLE: Texture2D = preload("res://sprites/Heroes/LyraChibi/PiezasPerfil/capa_idle.png")
const TEX_NORMAL_CAPA_WALK: Texture2D = preload("res://sprites/Heroes/LyraChibi/PiezasPerfil/capa_walk.png")
const TEX_NORMAL_CAPA_COMBATE: Texture2D = preload("res://sprites/Heroes/LyraChibi/PiezasCombate/capa_combate.png")
const TEX_NORMAL_CUERPO_IDLE: Texture2D = preload("res://sprites/Heroes/LyraChibi/PiezasPerfil/torso_cadera.png")
const TEX_NORMAL_CUERPO_COMBATE: Texture2D = preload("res://sprites/Heroes/LyraChibi/PiezasCombate/cuerpo_combate.png")
const TEX_NORMAL_CAPUCHA_IDLE: Texture2D = preload("res://sprites/Heroes/LyraChibi/PiezasPerfil/capucha_idle.png")
const TEX_NORMAL_CAPUCHA_COMBATE: Texture2D = preload("res://sprites/Heroes/LyraChibi/PiezasCombate/capucha_combate.png")
const TEX_NORMAL_PIERNA_IZQ: Texture2D = preload("res://sprites/Heroes/LyraChibi/PiezasPerfil/pierna_sombra.png")
const TEX_NORMAL_PIERNA_DER: Texture2D = preload("res://sprites/Heroes/LyraChibi/PiezasPerfil/pierna_base.png")
const TEX_NORMAL_BRAZO_BALLESTA: Texture2D = preload("res://sprites/Heroes/LyraChibi/PiezasCombate/brazo_combate_ballesta.png")
const TEX_NORMAL_BRAZO_DAGA: Texture2D = preload("res://sprites/Heroes/LyraChibi/PiezasCombate/brazo_combate_daga.png")

# --- REFERENCIAS A NODOS MODULARES Y VISUALES (ESTILO CHIBI ARTICULADO) ---
# Qué hace: Obtiene accesos directos a los componentes anatómicos en el árbol de nodos.
# Para qué sirve: Permitir modificar texturas, posiciones relativas y visibilidad en tiempo real.
# Cómo funciona: @onready resuelve las referencias cuando el nodo entra al árbol de escenas.
@onready var visual: Node2D = get_node_or_null("Visual")
@onready var animation_player: AnimationPlayer = get_node_or_null("AnimationPlayer")
@onready var slot_arma: Node2D = get_node_or_null("Visual/SlotArma")
@onready var punto_disparo: Marker2D = get_node_or_null("Visual/SlotArma/PuntoDisparo")
@onready var aura_desatada: CPUParticles2D = get_node_or_null("AuraDesatada")

# Piezas anatómicas modulares articuladas
@onready var capa_trasera: Sprite2D = get_node_or_null("Visual/CapaTrasera")
@onready var cuerpo_cadera: Sprite2D = get_node_or_null("Visual/CuerpoCadera")
@onready var pierna_izq: Sprite2D = get_node_or_null("Visual/PiernaIzq")
@onready var pierna_der: Sprite2D = get_node_or_null("Visual/PiernaDer")
@onready var capucha_rostro: Sprite2D = get_node_or_null("Visual/CapuchaRostro")
@onready var pierna_delantera: Sprite2D = get_node_or_null("Visual/PiernaDelantera")
@onready var pierna_trasera: Sprite2D = get_node_or_null("Visual/PiernaTrasera")

# Variantes del brazo orgánico transmutable en SlotArma
@onready var brazo_idle: Sprite2D = get_node_or_null("Visual/SlotArma/BrazoIdle")
@onready var brazo_ballesta: Sprite2D = get_node_or_null("Visual/SlotArma/BrazoBallesta")
@onready var brazo_daga: Sprite2D = get_node_or_null("Visual/SlotArma/BrazoDaga")

# Compatibilidad retroactiva con llamadas heredadas
@onready var cuerpo_gelatina: Sprite2D = cuerpo_cadera
@onready var torso: Sprite2D = cuerpo_cadera
@onready var cabeza: Sprite2D = capucha_rostro
@onready var brazo_base: Sprite2D = brazo_idle

## Estado booleano de la transformación Desatada (sincronizado con desatada_activa de Heroe.gd).
var esta_desatada: bool:
	get:
		return desatada_activa
	set(valor):
		if valor != desatada_activa:
			if valor:
				ejecutar_habilidad_desatada()
			else:
				desactivar_desatada()

## Escala de velocidad de reproducción base del AnimationPlayer (1.0 por defecto).
var _escala_velocidad_animacion_base: float = 1.0



# ==============================================================================
# CICLO DE VIDA: _ready()
# ==============================================================================
# Qué hace: Configura las estadísticas base, conecta señales e inicia el estado reposo.
# Para qué sirve: Garantizar que Lyra arranque en reposo con orientación y texturas correctas.
# Cómo funciona: Invoca super._ready() para inicializar atributos de Heroe.gd y configura Lyra.
func _ready() -> void:
	# Estadísticas base de combate de Lyra (Vigilante Linfocito)
	id_heroe = "lyra"
	nombre_heroe = "Lyra"
	rol_heroe = "Vigilante Linfocito"
	alcance_cuerpo_a_cuerpo = 40.0
	alcance_distancia = 220.0
	nombre_habilidad = "Desatada"
	tiempo_recarga_habilidad = 9.0

	# Vinculamos el punto de disparo balístico para la clase padre
	if punto_disparo != null:
		pivote_arma = punto_disparo
	elif slot_arma != null:
		pivote_arma = slot_arma

	# Inicializamos la clase padre Heroe.gd (física, navegación, salud y UI)
	super._ready()

	# Configuración de animación del AnimationPlayer:
	if animation_player != null:
		_escala_velocidad_animacion_base = animation_player.speed_scale
		if not animation_player.animation_finished.is_connected(_al_terminar_animacion):
			animation_player.animation_finished.connect(_al_terminar_animacion)

	# Aseguramos que el nodo de partículas del aura arranque apagado
	if aura_desatada != null:
		aura_desatada.emitting = false
		aura_desatada.visible = false

	# Orientación inicial mirando a la derecha hacia el frente del escenario
	orientar_personaje(false)

	# Preconfiguramos el brazo en reposo
	cambiar_modo_combate(ModoCombate.REPOSO)

	# Arrancamos la animación de reposo cíclica articulada
	reproducir_idle()


# ==============================================================================
# ORDEN DE DESPLAZAMIENTO TÁCTICO: ordenar_movimiento_a(nuevo_destino)
# ==============================================================================
# Qué hace: Sobrescribe la orden de movimiento táctico al hacer clic en el mapa.
# Para qué sirve:
# 1. Asegurar que desde el primerísimo instante (fotograma 0) Lyra mire hacia adelante
#    en dirección al destino, antes de que el motor de física comience a mover el cuerpo.
# 2. Cancelar cualquier preparación de ataque respetando la inmovilidad estricta.
# 3. Iniciar de inmediato la reproducción del ciclo de caminata 'walk' con piernas articuladas.
# Cómo funciona:
# - Calcula el delta en X (nuevo_destino.x - global_position.x).
# - Si delta_x > 0.1 orienta a la derecha (mirar_izquierda = false).
# - Si delta_x < -0.1 orienta a la izquierda (mirar_izquierda = true).
func ordenar_movimiento_a(nuevo_destino: Vector2) -> void:
	super.ordenar_movimiento_a(nuevo_destino)

	# Regla de oro táctica: al comenzar a desplazarse se anula la preparación de ataque
	listo_para_atacar = false

	# Si había una animación de ataque en curso, se interrumpe de inmediato para evitar deslizamientos:
	if animation_player != null and animation_player.is_playing():
		var anim_actual = animation_player.current_animation
		if anim_actual in ["attack_ranged", "attack_melee", "desatada_attack_ranged", "desatada_attack_melee"]:
			animation_player.stop()

	# Enfundamos armas y retornamos a reposo estrictamente tras detener cualquier ataque:
	cambiar_modo_combate(ModoCombate.REPOSO)

	# Orientación instantánea hacia el frente del vector de desplazamiento:
	var delta_x: float = nuevo_destino.x - global_position.x
	if abs(delta_x) > 0.1:
		orientar_personaje(delta_x < 0.0)

	# Reproducción inmediata del ciclo de caminata con piernas articuladas
	reproducir_caminata()


# ==============================================================================
# LÓGICA DE ORIENTACIÓN: orientar_personaje(mirar_izquierda)
# ==============================================================================
# Qué hace: Ajusta la escala horizontal (scale.x) y posición del contenedor Visual.
# Para qué sirve: Mantener a Lyra mirando siempre hacia adelante (en el sentido de avance),
#                 respetando que los sprites base están dibujados de fábrica mirando a la derecha (+X).
# Cómo funciona:
# - Los sprites base están orientados de forma nativa hacia la DERECHA (+X).
# - Para mirar a la DERECHA (mirar_izquierda = false):
#   visual.scale.x = +ESCALA_BASE (+1.5)
#   visual.position.x = -PIVOTE_CANVAS_X * ESCALA_BASE (-36.0 px para centrar el eje X=24 en X=0)
# - Para mirar a la IZQUIERDA (mirar_izquierda = true):
#   visual.scale.x = -ESCALA_BASE (-1.5) (espejado horizontal exacto)
#   visual.position.x = +PIVOTE_CANVAS_X * ESCALA_BASE (+36.0 px para reflejar el eje X=24 en X=0)
# - La escala vertical (scale.y) y posición vertical (position.y) se conservan estrictamente uniformes.
func orientar_personaje(mirar_izquierda: bool) -> void:
	super.orientar_personaje(mirar_izquierda)
	if visual == null:
		visual = get_node_or_null("Visual")
	if visual != null:
		var pos_y: float = -PIVOTE_CANVAS_Y * ESCALA_BASE # -63.0 píxeles
		if mirar_izquierda:
			visual.position.x = PIVOTE_CANVAS_X * ESCALA_BASE  # +36.0 píxeles
			visual.position.y = pos_y
			visual.scale.x = -ESCALA_BASE                      # Escala horizontal invertida (-1.5)
			visual.scale.y = ESCALA_BASE                       # Escala vertical uniforme (+1.5)
		else:
			visual.position.x = -PIVOTE_CANVAS_X * ESCALA_BASE # -36.0 píxeles
			visual.position.y = pos_y
			visual.scale.x = ESCALA_BASE                       # Escala horizontal frontal (+1.5)
			visual.scale.y = ESCALA_BASE                       # Escala vertical uniforme (+1.5)


# ==============================================================================
# BUCLE DE FÍSICA: ORIENTACIÓN DINÁMICA ESTRICTA (MOVIMIENTO VS COMBATE)
# ==============================================================================
# Qué hace: Controla en cada fotograma de física la orientación y animación del personaje.
# Para qué sirve:
# 1. Al desplazarse, la orientación horizontal se basa estrictamente en el signo de velocity.x,
#    asegurando que Lyra mire siempre hacia adelante en el sentido de su avance, sin caminar jamás de espaldas.
# 2. Al estar detenida, si tiene un enemigo fijado como blanco, lo encara mirándolo directamente.
# Cómo funciona:
# - Invoca super._physics_process(delta) para procesar la física y la navegación cinemática con NavMesh.
# - Si esta_moviendose es verdadero, evalúa el signo de velocity.x con un umbral numérico seguro (0.01).
# - Si velocity.x > 0.01: mira al frente a la derecha.
# - Si velocity.x < -0.01: mira al frente a la izquierda.
# - Si |velocity.x| <= 0.01 (movimiento puramente vertical), conserva la orientación anterior sin voltearse.
func _physics_process(delta: float) -> void:
	super._physics_process(delta)

	var esta_totalmente_detenida: bool = (not esta_moviendose) and velocity.is_zero_approx()

	if not esta_totalmente_detenida:
		# ==============================================================================
		# PRIORIDAD EXCLUSIVA: LOCOMOCIÓN Y BLOQUEO DE COMBATE EN DESPLAZAMIENTO
		# ==============================================================================
		# Mientras el personaje se encuentre en movimiento (walk o desplazándose):
		# 1. Los estados y armas de combate (ballesta/daga) quedan totalmente bloqueados:
		if modo_combate_actual != ModoCombate.REPOSO:
			cambiar_modo_combate(ModoCombate.REPOSO)
		listo_para_atacar = false

		# 2. Las animaciones de ataque quedan totalmente bloqueadas (se detienen si estuvieran activas):
		if animation_player != null and animation_player.is_playing():
			var anim_actual = animation_player.current_animation
			if anim_actual in ["attack_ranged", "attack_melee", "desatada_attack_ranged", "desatada_attack_melee"]:
				animation_player.stop()

		# 3. La orientación horizontal se basa estrictamente en el signo de la velocidad (velocity.x):
		if abs(velocity.x) > 0.01:
			orientar_personaje(velocity.x < 0.0)

		# 4. Reproducción ininterrumpida de la animación de caminata:
		reproducir_caminata()
	else:
		# ==============================================================================
		# ESTANDO COMPLETAMENTE DETENIDA (VELOCIDAD CERO)
		# ==============================================================================
		# Lyra solo debe cambiar a animaciones de ataque o sacar sus armas cuando esté
		# completamente detenida y tenga un objetivo a distancia de combate.
		var tiene_enemigo_valido: bool = (enemigo_objetivo != null and is_instance_valid(enemigo_objetivo) and not enemigo_objetivo.is_queued_for_deletion())

		if tiene_enemigo_valido:
			var dir_enemigo_x: float = enemigo_objetivo.global_position.x - global_position.x
			if abs(dir_enemigo_x) > 0.1:
				orientar_personaje(dir_enemigo_x < 0.0)

			var distancia: float = global_position.distance_to(enemigo_objetivo.global_position)
			if distancia <= alcance_cuerpo_a_cuerpo:
				if modo_combate_actual != ModoCombate.CUERPO_DAGA:
					cambiar_modo_combate(ModoCombate.CUERPO_DAGA)
			elif distancia <= alcance_distancia:
				if modo_combate_actual != ModoCombate.DISTANCIA_BALLESTA:
					cambiar_modo_combate(ModoCombate.DISTANCIA_BALLESTA)
			else:
				# Si el enemigo está fuera de distancia de combate, enfunda armas y reposa:
				if modo_combate_actual != ModoCombate.REPOSO:
					cambiar_modo_combate(ModoCombate.REPOSO)
		else:
			# Si está detenida sin enemigos cerca, debe permanecer estrictamente en reposo (idle):
			if modo_combate_actual != ModoCombate.REPOSO:
				cambiar_modo_combate(ModoCombate.REPOSO)

		# Retorno a reposo si no hay un ataque no cíclico en reproducción:
		reproducir_idle()


# ==============================================================================
# ESTADO DE COMBATE E INMOVILIDAD ESTRICTA: procesar_estado_combate(delta)
# ==============================================================================
# Qué hace: Controla el ritmo y cadencia de ataque respetando la inmovilidad estricta.
# Para qué sirve: Garantizar la regla táctica "NADIE ATACA MIENTRAS CAMINA".
# Cómo funciona:
# - Si se detecta cualquier movimiento o velocidad vectorial residual, se anula listo_para_atacar.
# - Solo cuando el personaje está totalmente inmóvil se descuenta el temporizador de ataque.
func procesar_estado_combate(delta: float) -> void:
	var esta_totalmente_inmovil: bool = (not esta_moviendose) and velocity.is_zero_approx()

	if not esta_totalmente_inmovil:
		# Bloqueo estricto: nadie ataca en movimiento
		listo_para_atacar = false
		return

	# Procesamiento de cadencia al estar detenida:
	if temporizador_ataque > 0.0:
		temporizador_ataque -= delta
		if temporizador_ataque <= 0.0:
			temporizador_ataque = 0.0
			listo_para_atacar = true
	else:
		listo_para_atacar = true

	# Con inmovilidad y cadencia lista, ataca al enemigo objetivo si existe:
	if listo_para_atacar and enemigo_objetivo != null and is_instance_valid(enemigo_objetivo) and not enemigo_objetivo.is_queued_for_deletion():
		ejecutar_ataque_a_objetivo(enemigo_objetivo)


# ==============================================================================
# EJECUCIÓN DE ATAQUE: ejecutar_ataque_a_objetivo(objetivo)
# ==============================================================================
# Qué hace: Conmuta dinámicamente entre Ballesta (distancia) y Daga (melee) según
#           la distancia relativa al enemigo, orientando el cuerpo hacia el blanco.
# Para qué sirve: Resolver el combate híbrido orgánico de Lyra según las reglas del juego.
func ejecutar_ataque_a_objetivo(objetivo: CharacterBody2D) -> bool:
	if not listo_para_atacar:
		return false

	# Doble verificación de inmovilidad estricta obligatoria (bloqueo total en marcha):
	if esta_moviendose or not velocity.is_zero_approx():
		listo_para_atacar = false
		cambiar_modo_combate(ModoCombate.REPOSO)
		return false

	if objetivo == null or not is_instance_valid(objetivo) or objetivo.is_queued_for_deletion():
		return false

	var distancia: float = global_position.distance_to(objetivo.global_position)

	# Orientación inmediata al blanco antes de disparar o golpear:
	var dir_x: float = objetivo.global_position.x - global_position.x
	if abs(dir_x) > 0.1:
		orientar_personaje(dir_x < 0.0)

	if distancia <= alcance_cuerpo_a_cuerpo:
		# --- MODALIDAD CUERPO A CUERPO (BRAZO DAGA CON HOJA BIO-CORTANTE VERDE) ---
		if modo_combate_actual != ModoCombate.CUERPO_DAGA:
			cambiar_modo_combate(ModoCombate.CUERPO_DAGA)

		reproducir_animacion_ataque_daga()

		contador_ataques_melee += 1
		var es_tercer_golpe: bool = (contador_ataques_melee % 3 == 0)

		if objetivo.has_method("recibir_dano"):
			objetivo.recibir_dano(poder_ataque)

		# FASE 10 & 11: Aplicación de Robo de Vida pasivo por equipamiento en ataque cuerpo a cuerpo:
		aplicar_robo_de_vida(poder_ataque)

		# Pasiva de veneno celular en el tercer golpe consecutivo o en frenesí "Desatada"
		if es_tercer_golpe or desatada_activa:
			if objetivo.has_method("aplicar_veneno"):
				objetivo.aplicar_veneno(20.0, 3.5)
	else:
		# --- MODALIDAD A DISTANCIA (BRAZO BALLESTA CON VIROTE ORGÁNICO CIAN) ---
		if modo_combate_actual != ModoCombate.DISTANCIA_BALLESTA:
			cambiar_modo_combate(ModoCombate.DISTANCIA_BALLESTA)

		reproducir_animacion_disparo_ballesta()

		contador_ataques_distancia += 1
		var es_tercer_disparo: bool = (contador_ataques_distancia % 3 == 0)

		var escena_proyectil: PackedScene = load("res://escenas/ProyectilOrganico.tscn")
		if escena_proyectil != null:
			var instancia_saeta: Area2D = escena_proyectil.instantiate() as Area2D
			if instancia_saeta != null:
				var contenedor: Node = get_parent()
				if contenedor != null:
					contenedor.add_child(instancia_saeta)
				else:
					get_tree().current_scene.add_child(instancia_saeta)

				# Balística precisa desde la boca de la ballesta al centro de colisión del enemigo
				var punto_origen: Vector2 = obtener_punto_salida_proyectil()
				var centro_objetivo: Vector2 = obtener_centro_objetivo(objetivo)
				var vector_direccion: Vector2 = punto_origen.direction_to(centro_objetivo)

				if instancia_saeta.has_method("disparar"):
					# ProyectilOrganico incluye la pasiva de retroceso y aturdimiento en el 3er disparo,
					# el parámetro de estado Desatada para mutar a rojo brillante y la referencia a self (Lyra)
					# para activar automáticamente el Robo de Vida al impactar a distancia:
					instancia_saeta.disparar(punto_origen, vector_direccion, poder_ataque, es_tercer_disparo, desatada_activa, desatada_activa, self)

	ataque_ejecutado.emit(poder_ataque, global_position)
	temporizador_ataque = tiempo_entre_ataques
	listo_para_atacar = false
	return true


# ==============================================================================
# BALÍSTICA Y PUNTOS DE SALIDA DEL PROYECTIL
# ==============================================================================

## Obtiene la posición global exacta de salida del proyectil cian desde la punta del BrazoBallesta.
func obtener_punto_salida_proyectil() -> Vector2:
	if punto_disparo != null and is_instance_valid(punto_disparo):
		return punto_disparo.global_position

	# Respaldo geométrico de alta fidelidad según la orientación visual:
	var mirando_a_la_derecha: bool = (visual != null and visual.scale.x > 0.0)
	var offset_x: float = 24.0 if mirando_a_la_derecha else -24.0
	return global_position + Vector2(offset_x, -24.0)


## Obtiene el centro de colisión del enemigo para disparar con precisión rectilínea.
func obtener_centro_objetivo(objetivo: CharacterBody2D) -> Vector2:
	if objetivo == null or not is_instance_valid(objetivo):
		return global_position

	var colision = objetivo.get_node_or_null("ColisionCircular")
	if colision != null and colision is CollisionShape2D:
		return colision.global_position
	var colision_generica = objetivo.get_node_or_null("CollisionShape2D")
	if colision_generica != null and colision_generica is CollisionShape2D:
		return colision_generica.global_position
	return objetivo.global_position + Vector2(0.0, -16.0)


# ==============================================================================
# GESTIÓN DE ANIMACIONES EN ANIMATIONPLAYER
# ==============================================================================

## Inicia la animación de reposo cíclica (idle o desatada_idle según esta_desatada).
func reproducir_idle() -> void:
	if animation_player == null:
		return
	var anim_idle: String = "desatada_idle" if esta_desatada else "idle"
	if not animation_player.has_animation(anim_idle):
		anim_idle = "idle"
	var actual: String = animation_player.current_animation
	# No interrumpir si hay un golpe o disparo en curso del estado activo
	var ataques_activos: Array = ["desatada_attack_ranged", "desatada_attack_melee"] if esta_desatada else ["attack_ranged", "attack_melee"]
	if animation_player.is_playing() and (actual in ataques_activos):
		return
	if actual != anim_idle:
		animation_player.play(anim_idle)
		animation_player.advance(0.0)


## Inicia la animación de caminata fluida (walk o desatada_walk según esta_desatada).
func reproducir_caminata() -> void:
	if animation_player == null:
		return
	var anim_walk: String = "desatada_walk" if esta_desatada else "walk"
	if not animation_player.has_animation(anim_walk):
		anim_walk = "desatada_run" if esta_desatada else "run"
	if not animation_player.has_animation(anim_walk):
		anim_walk = "walk"
	if animation_player.has_animation(anim_walk):
		var actual: String = animation_player.current_animation
		if actual != anim_walk:
			animation_player.play(anim_walk)
			animation_player.advance(0.0)


## Transición automática al finalizar animaciones de ataque no cíclicas.
func _al_terminar_animacion(nombre_anim: StringName) -> void:
	if nombre_anim in [&"attack_ranged", &"attack_melee", &"desatada_attack_ranged", &"desatada_attack_melee"]:
		if esta_moviendose or not velocity.is_zero_approx():
			cambiar_modo_combate(ModoCombate.REPOSO)
			reproducir_caminata()
		else:
			# Si sigue detenida y ya no hay enemigo en rango, guardar armas y volver a reposo:
			var sigue_con_blanco: bool = (enemigo_objetivo != null and is_instance_valid(enemigo_objetivo) and not enemigo_objetivo.is_queued_for_deletion())
			if not sigue_con_blanco:
				cambiar_modo_combate(ModoCombate.REPOSO)
			reproducir_idle()


## Conmuta el modo de combate activo y sincroniza visibilidad de piezas en SlotArma y extremidades.
# Garantiza que slot_arma mantenga su escala uniforme Vector2(1, 1) sin contrastes de tamaño.
func cambiar_modo_combate(nuevo_modo: ModoCombate) -> void:
	# Bloqueo estricto: mientras el personaje se encuentre en movimiento (walk o desplazándose),
	# la animación y los estados de combate (ballesta/daga) quedan totalmente bloqueados:
	if esta_moviendose or not velocity.is_zero_approx():
		nuevo_modo = ModoCombate.REPOSO

	modo_combate_actual = nuevo_modo

	# Sincronizamos la visibilidad estricta de las variantes del brazo chibi en SlotArma:
	if brazo_idle != null:
		brazo_idle.visible = (modo_combate_actual == ModoCombate.REPOSO)
	if brazo_ballesta != null:
		brazo_ballesta.visible = (modo_combate_actual == ModoCombate.DISTANCIA_BALLESTA)
	if brazo_daga != null:
		brazo_daga.visible = (modo_combate_actual == ModoCombate.CUERPO_DAGA)

	# Sincronización de extremidades inferiores según modo normal vs desatada:
	if esta_desatada:
		if pierna_delantera != null:
			pierna_delantera.visible = true
		if pierna_trasera != null:
			pierna_trasera.visible = true
		if pierna_izq != null:
			pierna_izq.visible = false
		if pierna_der != null:
			pierna_der.visible = false
	else:
		if pierna_delantera != null:
			pierna_delantera.visible = false
		if pierna_trasera != null:
			pierna_trasera.visible = false
		var mostrar_piernas: bool = (modo_combate_actual == ModoCombate.REPOSO) or esta_moviendose
		if pierna_izq != null:
			pierna_izq.visible = mostrar_piernas
		if pierna_der != null:
			pierna_der.visible = mostrar_piernas

	# Aseguramos escala normalizada uniforme estricta en SlotArma
	if slot_arma != null:
		slot_arma.scale = Vector2(1.0, 1.0)


## Reproduce la animación de disparo con ballesta (anticipación, disparo balístico y retroceso).
func reproducir_animacion_disparo_ballesta() -> void:
	# Bloqueo estricto: si se encuentra en movimiento no se dispara la animación de ataque
	if esta_moviendose or not velocity.is_zero_approx():
		return
	var anim_ataque: String = "desatada_attack_ranged" if esta_desatada else "attack_ranged"
	if animation_player != null and animation_player.has_animation(anim_ataque):
		animation_player.play(anim_ataque)
		animation_player.advance(0.0)
	else:
		super.reproducir_animacion_disparo_ballesta()


## Reproduce la animación de ataque cuerpo a cuerpo con daga (anticipación, lunge y estocada).
func reproducir_animacion_ataque_daga() -> void:
	# Bloqueo estricto: si se encuentra en movimiento no se dispara la animación de ataque
	if esta_moviendose or not velocity.is_zero_approx():
		return
	var anim_ataque: String = "desatada_attack_melee" if esta_desatada else "attack_melee"
	if animation_player != null and animation_player.has_animation(anim_ataque):
		animation_player.play(anim_ataque)
		animation_player.advance(0.0)
	else:
		super.reproducir_animacion_ataque_daga()


# ==============================================================================
# GESTIÓN DEL ESTADO "DESATADA": ACTIVACIÓN, BUFFS, AURA Y PIEZAS VISUALES
# ==============================================================================

## Sobrescribe la activación de la habilidad "Desatada" para aplicar el intercambio
## de sprites modulares, encender el aura de partículas carmesí, acelerar el AnimationPlayer
## (+20%) e incrementar la velocidad de movimiento (+40%) y daño biológico letal (+50%).
func ejecutar_habilidad_desatada() -> void:
	# 1. Ejecución matemática base en Heroe.gd (temporizador, buffs de daño, cadencia y velocidad):
	super.ejecutar_habilidad_desatada()

	# 2. Mantenemos modulación cromática limpia en blanco puro para que los sprites nativos
	#    de Desatada/Piezas/ se exhiban con su pixel art y colores originales sin teñir de magenta:
	modulate = Color(1.0, 1.0, 1.0, 1.0)

	# 3. Activación de efectos visuales, intercambio de texturas y aceleración de animación:
	activar_modo_desatada_visual()


## Sobrescribe la finalización del estado "Desatada" para restablecer exactamente todas
## las texturas originales de Lyra, apagar el aura de partículas y normalizar la velocidad.
func desactivar_desatada() -> void:
	# 1. Normalización matemática base en Heroe.gd:
	super.desactivar_desatada()

	# 2. Restauración visual idéntica al estado normal:
	desactivar_modo_desatada_visual()


## Realiza el intercambio completo de texturas de Sprite2D a las de Desatada/Piezas/,
## activa el aura carmesí y sincroniza las extremidades inferiores articuladas.
func activar_modo_desatada_visual() -> void:
	# A) Activación del Aura de Energía Carmesí (Partículas nativas sin sprites externos):
	if aura_desatada != null:
		aura_desatada.visible = true
		aura_desatada.emitting = true
		aura_desatada.restart()

	# B) Intercambio de texturas y sincronización de pivotes en el contenedor Visual:
	if capa_trasera != null:
		capa_trasera.texture = TEX_DESATADA_CAPA
		capa_trasera.position = Vector2(3, 4)

	if cuerpo_cadera != null:
		cuerpo_cadera.texture = TEX_DESATADA_CUERPO
		cuerpo_cadera.position = Vector2(8, 22)

	if capucha_rostro != null:
		capucha_rostro.texture = TEX_DESATADA_CAPUCHA
		capucha_rostro.position = Vector2(18, 7)

	# Extremidades inferiores Desatadas (PiernaDelantera y PiernaTrasera articuladas):
	if pierna_delantera != null:
		pierna_delantera.texture = TEX_DESATADA_PIERNA_DELANTERA
		pierna_delantera.position = Vector2(20, 34)
		pierna_delantera.visible = true

	if pierna_trasera != null:
		pierna_trasera.texture = TEX_DESATADA_PIERNA_TRASERA
		pierna_trasera.position = Vector2(26, 34)
		pierna_trasera.visible = true

	if pierna_izq != null:
		pierna_izq.visible = false
	if pierna_der != null:
		pierna_der.visible = false

	# Variantes de brazos en SlotArma:
	if slot_arma != null:
		slot_arma.position = Vector2(28, 24)

	if brazo_idle != null:
		brazo_idle.texture = TEX_DESATADA_BRAZO_IDLE
		brazo_idle.position = Vector2(-1, 0)

	if brazo_ballesta != null:
		brazo_ballesta.texture = TEX_DESATADA_BRAZO_RANGO
		brazo_ballesta.position = Vector2(-1, -3)

	if brazo_daga != null:
		brazo_daga.texture = TEX_DESATADA_BRAZO_MELEE
		brazo_daga.position = Vector2(-1, -1)

	if punto_disparo != null:
		punto_disparo.position = Vector2(16, 0)

	# C) Sincronizamos la visibilidad del brazo activo según el modo de combate:
	cambiar_modo_combate(modo_combate_actual)

	# D) Refrescamos la animación activa de inmediato según locomoción:
	if esta_moviendose or not velocity.is_zero_approx():
		reproducir_caminata()
	else:
		reproducir_idle()


## Restablece fielmente las texturas originales, apaga el aura y oculta extremidades de Desatada.
func desactivar_modo_desatada_visual() -> void:
	# A) Apagamos el nodo de partículas del aura:
	if aura_desatada != null:
		aura_desatada.emitting = false
		aura_desatada.visible = false

	# B) Ocultamos las extremidades inferiores del set Desatada:
	if pierna_delantera != null:
		pierna_delantera.visible = false
	if pierna_trasera != null:
		pierna_trasera.visible = false

	# C) Restauramos las texturas y posiciones base del estado normal:
	if capa_trasera != null:
		capa_trasera.texture = TEX_NORMAL_CAPA_IDLE
		capa_trasera.position = Vector2(15, 21)

	if cuerpo_cadera != null:
		cuerpo_cadera.texture = TEX_NORMAL_CUERPO_IDLE
		cuerpo_cadera.position = Vector2(22, 21)

	if capucha_rostro != null:
		capucha_rostro.texture = TEX_NORMAL_CAPUCHA_IDLE
		capucha_rostro.position = Vector2(13, 3)

	if pierna_izq != null:
		pierna_izq.texture = TEX_NORMAL_PIERNA_IZQ
		pierna_izq.position = Vector2(26, 33)

	if pierna_der != null:
		pierna_der.texture = TEX_NORMAL_PIERNA_DER
		pierna_der.position = Vector2(26, 33)

	if slot_arma != null:
		slot_arma.position = Vector2(24, 20)

	if brazo_idle != null:
		brazo_idle.texture = null
		brazo_idle.position = Vector2(0, 0)

	if brazo_ballesta != null:
		brazo_ballesta.texture = TEX_NORMAL_BRAZO_BALLESTA
		brazo_ballesta.position = Vector2(-1, -5)

	if brazo_daga != null:
		brazo_daga.texture = TEX_NORMAL_BRAZO_DAGA
		brazo_daga.position = Vector2(-1, -4)

	if punto_disparo != null:
		punto_disparo.position = Vector2(22, 4)

	# D) Sincronizamos brazos y restauramos las texturas base según la postura actual:
	cambiar_modo_combate(modo_combate_actual)

	# E) Refrescamos la animación normal:
	if esta_moviendose or not velocity.is_zero_approx():
		reproducir_caminata()
	else:
		reproducir_idle()
