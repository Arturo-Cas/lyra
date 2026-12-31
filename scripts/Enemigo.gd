# ==============================================================================
# SCRIPT DEL ENEMIGO BASE: Enemigo.gd
# ==============================================================================
# Este script controla el comportamiento básico de las entidades enemigas (patógenos).
# Hereda de CharacterBody2D, la clase predilecta de Godot 4 para personajes y entidades
# con movimiento cinemático que resuelven colisiones con el entorno físico.
# ==============================================================================
extends CharacterBody2D

# --- DEFINICIÓN DE SEÑALES ---
# Qué hace: Declara eventos emisibles para que otros sistemas (combate, interfaz, oleadas) puedan escucharlos.
# Para qué sirve: Notifica cuando el enemigo ataca, sufre daño o es derrotado, desacoplando la lógica.
# Cómo funciona: Se disparan usando .emit() o emit_signal(), enviando datos como argumentos a los suscriptores.
signal ataque_ejecutado(dano: float, posicion_origen: Vector2)
signal dano_recibido(vida_restante: float, cantidad_dano: float)
signal enemigo_muerto(enemigo_instancia: CharacterBody2D)

# --- ESTADÍSTICAS Y CONFIGURACIONES EXPORTADAS ---
# Qué hace: Expone variables tipadas en el panel Inspector de Godot con @export.
# Para qué sirve: Permite calibrar la vida, daño, velocidad y rangos de cada enemigo sin tocar el código.
# Cómo funciona: Las variables con @export son serializadas por Godot e interpretadas según su tipo.

@export_group("Configuración de Drops y Recompensas (Fase 11)")
## Probabilidad de que el enemigo suelte Materiales de Mejora Celular (18% balanceado).
@export_range(0.0, 1.0) var probabilidad_drop_material: float = 0.18

## Probabilidad de que el enemigo suelte un Artefacto directo equipable (8% balanceado).
@export_range(0.0, 1.0) var probabilidad_drop_artefacto: float = 0.08

## Escena del coleccionable visual a instanciar en el mapa arterial.
@export var escena_recompensa_drop: PackedScene = preload("res://escenas/RecompensaDrop.tscn")

@export_group("Datos del Enemigo")
## Identificador único de la especie del enemigo (ej. "bacteria_basica", "virus_veloz").
@export var id_enemigo: String = "bacteria_basica"

## Indica si este enemigo es un Jefe de Mundo (inmune a retroceso y desplazamientos forzados)
@export var es_jefe: bool = false

## Cantidad de experiencia otorgada al héroe que lo derrote (balanceado para campaña de 15 niveles)
@export var experiencia_al_morir: int = 5

## Último héroe que impactó o asestó daño a este enemigo (para otorgar XP al morir)
var ultimo_heroe_atacante: Node = null

## Nombre en pantalla para mostrar en la interfaz o depuración.
@export var nombre_enemigo: String = "Bacteria Patógena"

@export_group("Estadísticas de Combate")
## Puntos de vida máximos que posee la entidad patógena.
@export var vida_maxima: float = 140.0

## Puntos de vida actuales del enemigo.
var vida_actual: float = 140.0

## Cantidad de daño ofensivo que inflige al golpear a un héroe.
@export var poder_ataque: float = 24.0

## Defensa base que mitiga el daño entrante.
@export var defensa: float = 2.0

## Velocidad de desplazamiento cinemático en píxeles por segundo.
@export var velocidad_movimiento: float = 90.0

## Rango de ataque efectivo para detenerse y golpear.
@export var alcance_ataque: float = 38.0

## Cadencia de ataque: intervalo mínimo de espera (segundos) entre cada golpe consecutivo.
@export var tiempo_entre_ataques: float = 1.2

# --- CONTROL DE ESTADOS ALTERADOS (RETROCESO, ATURDIMIENTO Y VENENO) ---
# Qué hace: Define variables para gestionar efectos de control de masas e impactos de Lyra.
# Para qué sirve: Soportar la pasiva de 3er golpe de ballesta (retroceso + aturdimiento)
#                 y el veneno de la daga / modo Desatada.
# Cómo funciona: Se procesan contadores de tiempo regresivos en _physics_process().

## Vector de velocidad de empuje físico aplicado por impactos contundentes (retroceso/knockback).
var velocidad_retroceso: Vector2 = Vector2.ZERO

## Tasa de desaceleración del empuje en píxeles por segundo al cuadrado.
const FRICCION_RETROCESO: float = 800.0

## Temporizador que mide la duración restante del estado de aturdimiento (stun).
var temporizador_aturdimiento: float = 0.0

## Bandera booleana que indica si el patógeno está incapacitado para moverse y atacar.
var esta_aturdido: bool = false

## Temporizador para el efecto de veneno persistente en el tiempo (DoT).
var temporizador_veneno: float = 0.0

## Cantidad de daño por segundo que inflige la toxina activa.
var dano_veneno_por_segundo: float = 0.0

## Intervalo en segundos entre cada pulsación de daño por veneno.
const INTERVALO_TICK_VENENO: float = 0.5
var temporizador_tick_veneno: float = 0.0

## Bandera que indica si el enemigo está sufriendo intoxicación celular.
var esta_envenenado: bool = false

# --- PASIVA DE AURA: CATÁLISIS ACELERADA / VULNERABILIDAD ENZIMÁTICA ---
var esta_vulnerable_enzimatico: bool = false
var temporizador_vulnerabilidad: float = 0.0
var _etiqueta_vul_aura: Node2D = null

# --- EVOLUCIÓN PASIVA 2 PHAGOS: CORROSIÓN VIRULENTA (REDUCCIÓN DE ATK) ---
var esta_atk_reducido_phagos: bool = false
var temporizador_atk_reducido_phagos: float = 0.0
var factor_reduccion_atk_phagos: float = 0.65
var _aura_atk_phagos: Line2D = null
var _etiqueta_atk_phagos: Node2D = null

# --- PASIVA DE PHAGOS: CONTRAATAQUE ENZIMÁTICO (RALENTIZACIÓN) ---
var esta_ralentizado: bool = false
var temporizador_ralentizacion: float = 0.0
var factor_ralentizacion: float = 1.0

# --- CONTROL DEL TEMPORIZADOR DE ATAQUE Y REGLA DE INMOVILIDAD ESTRICTA ---
# Qué hace: Controla el tiempo de enfriamiento (cooldown) y el bloqueo ofensivo.
# Para qué sirve: Garantiza la regla de oro: "Nadie ataca mientras camina".
#                 Los enemigos solo pueden cargar o descontar su temporizador al estar 100% detenidos.
# Cómo funciona: Variable numérica flotante que se resta con el delta de física exclusivamente
#                 si la velocidad vectorial es cero y no existe desplazamiento activo.
var temporizador_ataque: float = 0.0

## Bandera que determina si el enemigo puede asestar un golpe en este instante.
var listo_para_atacar: bool = false
var _ultimo_xp_combate_ms: int = 0

# --- CONTROL DE ESTADO DE NAVEGACIÓN Y OBJETIVO VIVO ---
# Qué hace: Almacena el nodo del héroe perseguido y el estado de traslación cinemática.
# Para qué sirve: Saber hacia quién debe orientarse el movimiento y si el enemigo está en tránsito.
# Cómo funciona: Se mantiene una referencia a la instancia del héroe (CharacterBody2D) y una bandera booleana.
var objetivo_actual: Node2D = null
var esta_moviendose: bool = false
var _tiempo_atascado_pared: float = 0.0
var _ultima_pos_atascado: Vector2 = Vector2.ZERO

## Temporizador para alternar ataques contra el Muro en niveles de defensa
var temporizador_ataque_muro: float = 0.0
var atacando_muro_temporal: bool = false
var es_nivel_10: bool = false

## Intervalo en segundos para refrescar la búsqueda del héroe vivo más cercano.
## Esto optimiza el rendimiento evitando escanear todo el árbol en cada frame de física.
const INTERVALO_BUSQUEDA_OBJETIVO: float = 0.25
var temporizador_busqueda: float = 0.0

# --- REFERENCIAS A NODOS HIJOS (ESTRUCTURA ESTRICTA EN ESPAÑOL) ---
# Qué hace: Obtiene accesos directos cacheados a los nodos secundarios con @onready.
# Para qué sirve: Optimiza el rendimiento evitando búsquedas en el árbol en cada fotograma.
# Cómo funciona: Se resuelven de inmediato al integrarse la escena en el SceneTree de forma defensiva.
@onready var colision_circular: CollisionShape2D = get_node_or_null("ColisionCircular") if has_node("ColisionCircular") else get_node_or_null("ColisionCuerpo")
@onready var sprite_enemigo: Sprite2D = get_node_or_null("SpriteEnemigo")
@onready var barra_vida: ProgressBar = get_node_or_null("BarraVida")
@onready var area_deteccion: Area2D = get_node_or_null("AreaDeteccion")
@onready var animation_player: AnimationPlayer = $AnimationPlayer if has_node("AnimationPlayer") else null

# Control de Destello de Impacto (Hit Flash)
var material_hit_flash: ShaderMaterial = null
var tween_hit_flash: Tween = null

# Indicador visual de objetivo fijado manualmente por el jugador (Flecha roja flotante sutil)
var circulo_objetivo_rojo: Node2D = null
var esta_marcado_como_objetivo: bool = false

# Efecto visual de burbujas de veneno (CPUParticles2D)
var particulas_veneno: CPUParticles2D = null

# --- FASE 5: INTEGRACIÓN DEL NODO AGENTE DE NAVEGACIÓN 2D ---
# Qué hace: Obtiene la referencia directa al nodo NavigationAgent2D hijo llamado 'AgenteNavegacion'.
# Para qué sirve en el contexto del juego:
#   Permite al patógeno consultar al NavigationServer2D para perseguir a los héroes de forma fluida,
#   evitando quedar atrapado o trabado contra los obstáculos estáticos (coágulos arteriales y abismos).
# Cómo funciona e interactúa con la malla de navegación en Godot 4:
#   1. AgenteNavegacion interactúa con la región de navegación activa (RegionNavegacion) en el mapa 2D.
#   2. target_position: Al asignarle la posición global del héroe objetivo, el NavigationServer2D
#      computa el camino de menor coste sobre los polígonos de la malla arterial.
#   3. get_next_path_position(): Entrega de manera continua las coordenadas del siguiente punto de paso,
#      generando una persecución fluida que bordea curvas de obstáculos en lugar de viajar en línea recta ciega.
#   4. path_desired_distance (8.0 px): Distancia a cada waypoint intermedio para avanzar al siguiente punto de ruta.
#   5. target_desired_distance (28.0 px): Distancia deseada hasta el objetivo final. Para el patógeno,
#      este margen está coordinado con su alcance_ataque (38.0 px), permitiéndole detener su persecución
#      y entrar inmediatamente en su estado de inmovilidad estricta para golpear sin colisionar frontalmente.
#   6. radius (16.0 px): Radio físico/espacial del agente para cálculos de navegación y evitación en el lecho vascular.
@onready var agente_navegacion: NavigationAgent2D = get_node_or_null("AgenteNavegacion")


# ==============================================================================
# CICLO DE VIDA: _ready()
# ==============================================================================
# Qué hace: Se ejecuta una única vez cuando el nodo y sus componentes hijos entran en escena.
# Para qué sirve: Configura capas de colisión física (Capa 3), grupos, inicializa vida e interfaz.
# Cómo funciona:
# 1. Configuración de capas físicas (bitmasks):
#    - collision_layer = 4 (Capa 3 de Godot: "Enemigos", bit 3).
#    - collision_mask = 1 (Capa 1: "Obstaculos", bit 1). Los enemigos colisionan con paredes y coágulos.
# 2. Registra el enemigo en el grupo global "enemigos" para facilitar consultas centralizadas.
# 3. y_sort_enabled = true para que el motor ordene visualmente según el eje vertical Y.
# 4. Inicializa vida y ejecuta una primera búsqueda del héroe más cercano.
var _dificultad_aplicada: bool = false

func _aplicar_dificultad_historia() -> void:
	if _dificultad_aplicada:
		return
	_dificultad_aplicada = true
	if GestorGlobal == null or not GestorGlobal.has_method("obtener_mods_dificultad_actual"):
		return
	var mods: Dictionary = GestorGlobal.obtener_mods_dificultad_actual()
	var m_vida: float = float(mods.get("vida", 1.0))
	var m_dano: float = float(mods.get("dano", 1.0))
	var m_def: float = float(mods.get("defensa", 1.0))
	var m_vel: float = float(mods.get("velocidad", 1.0))
	var m_cad: float = float(mods.get("cadencia_ataque", 1.0))
	var m_xp: float = float(mods.get("recompensa_xp", 1.0))
	var m_drop: float = float(mods.get("prob_drop", 1.0))
	if is_equal_approx(m_vida, 1.0) and is_equal_approx(m_dano, 1.0) and is_equal_approx(m_def, 1.0) and is_equal_approx(m_vel, 1.0) and is_equal_approx(m_cad, 1.0):
		return
	vida_maxima = maxf(1.0, vida_maxima * m_vida)
	vida_actual = vida_maxima
	poder_ataque = maxf(1.0, poder_ataque * m_dano)
	defensa = maxf(0.0, defensa * m_def)
	velocidad_movimiento = maxf(10.0, velocidad_movimiento * m_vel)
	tiempo_entre_ataques = maxf(0.25, tiempo_entre_ataques * m_cad)
	experiencia_al_morir = maxi(1, roundi(float(experiencia_al_morir) * m_xp))
	probabilidad_drop_material = clampf(probabilidad_drop_material * m_drop, 0.0, 1.0)
	probabilidad_drop_artefacto = clampf(probabilidad_drop_artefacto * m_drop, 0.0, 1.0)

func _obtener_escena_actual() -> Node:
	if not is_inside_tree():
		return null
	var arbol: SceneTree = get_tree()
	return arbol.current_scene if arbol != null else null

func _ready() -> void:
	# --- CONFIGURACIÓN DE COLISIÓN (CAPA 3: ENEMIGOS) ---
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	# Qué hace: Asigna mediante campos de bits (bitmask) la pertenencia y las máscaras de colisión.
	# Para qué sirve: Cumplir con la matriz física del proyecto donde los enemigos pertenecen a la Capa 3.
	# Cómo funciona: En Godot 4, cada capa física N corresponde a la máscara binaria 1 << (N - 1):
	#   - Capa 1 (Obstáculos) = 1 (0b001)
	#   - Capa 2 (Héroes)     = 2 (0b010)
	#   - Capa 3 (Enemigos)   = 4 (0b100)
	# collision_layer = 4 sitúa al enemigo en la Capa 3.
	# collision_mask = 1 indica que solo resuelve colisiones de cuerpo sólido contra la Capa 1 (Obstáculos).
	collision_layer = 4
	collision_mask = 1

	# Agregamos esta entidad al grupo "enemigos" de Godot para facilitar su rastreo por el gestor de combate.
	add_to_group("enemigos")

	# Aplicamos multiplicadores de dificultad del modo historia una sola vez por enemigo
	_aplicar_dificultad_historia()

	# Permitir selección directa con clic/toque del ratón
	input_pickable = true

	# Inicializamos el círculo rojo indicador de objetivo manual
	_inicializar_circulo_objetivo_rojo()

	# --- PROFUNDIDAD VISUAL Y-SORT ---
	# Qué hace: Habilita el ordenamiento dinámico de profundidad en el eje vertical Y.
	# Para qué sirve: Lograr que entidades más abajo en pantalla se dibujen enfrente de las de arriba.
	# Cómo funciona: Compara la posición global Y del origen (pies) de cada nodo.
	y_sort_enabled = true
	z_index = 0

	# En niveles de defensa (9 y 10), configuramos tiempos de ataque al muro con menor frecuencia en Nivel 10
	var nivel_actual = _obtener_escena_actual()
	es_nivel_10 = (nivel_actual != null and "numero_nivel_actual" in nivel_actual and nivel_actual.numero_nivel_actual == 10)
	if es_nivel_10:
		temporizador_ataque_muro = randf_range(7.0, 12.0)
	else:
		temporizador_ataque_muro = randf_range(2.5, 5.0)

	# Reducción general de velocidad de desplazamiento para enemigos normales (ambos modos):
	if not es_jefe:
		velocidad_movimiento *= 0.78

	# Ajustes ofensivos graduales aislados a los primeros niveles de Historia.
	var escena_nivel = _obtener_escena_actual()
	var numero_nivel_historia: int = -1
	if escena_nivel != null and "numero_nivel_actual" in escena_nivel:
		numero_nivel_historia = int(escena_nivel.get("numero_nivel_actual"))

	if numero_nivel_historia == 1:
		var factor_vida: float = 0.15
		var factor_dano: float = 0.10
		vida_maxima *= factor_vida
		velocidad_movimiento *= 0.70
		poder_ataque *= factor_dano
	elif numero_nivel_historia >= 3 and numero_nivel_historia <= 4 and not es_jefe:
		# Niveles 3 y 4: reduce levemente el daño estándar sin alterar enemigos fuertes ni otros mundos.
		poder_ataque *= 0.85
	elif numero_nivel_historia >= 6 and numero_nivel_historia <= 14:
		var paso_nivel: int = numero_nivel_historia - 5
		if es_jefe:
			var factor_vida_jefe: float = 1.0 + float(paso_nivel) * 0.11
			var bono_defensa_jefe: float = 2.0 + float(paso_nivel) * 0.55
			vida_maxima = snapped(vida_maxima * factor_vida_jefe, 1.0)
			defensa += snapped(bono_defensa_jefe, 0.5)
		else:
			var factor_vida_enemigo: float = 1.15 + float(paso_nivel - 1) * 0.13
			var bono_defensa_enemigo: float = 1.0 + float(paso_nivel) * 0.6
			vida_maxima = snapped(vida_maxima * factor_vida_enemigo, 1.0)
			defensa += snapped(bono_defensa_enemigo, 0.5)

	# Asignamos la vida inicial al tope máximo estipulado.
	vida_actual = vida_maxima

	# Inicializamos la barra de vida gráfica flotante.
	actualizar_interfaz_visual()

	# Escala aumentada 1.5x en el sprite del enemigo
	if sprite_enemigo != null:
		sprite_enemigo.scale = Vector2(1.5, 1.5)
	_registrar_enciclopedia_enemigo()


func _registrar_enciclopedia_enemigo() -> void:
	var gestor := get_node_or_null("/root/GestorGlobal")
	if gestor == null or not gestor.has_method("registrar_descubrimiento_enciclopedia"):
		return
	var nom: String = (str(nombre_enemigo) + " " + str(scene_file_path)).to_lower()
	var id_enc: String = ""
	if nom.contains("megacariocito") or nom.contains("jefemundo1"):
		id_enc = "megacariocito"
	elif nom.contains("xeno"):
		id_enc = "xeno_cyst"
	elif nom.contains("nexo"):
		id_enc = "nexo_igneo"
	elif nom.contains("coraza"):
		id_enc = "coraza_hematica"
	elif nom.contains("espicul") or nom.contains("espícul"):
		id_enc = "espiculo"
	elif nom.contains("trombo"):
		id_enc = "trombo_vastago"
	elif nom.contains("tentaculo") or nom.contains("bacteria"):
		id_enc = "bacteria_tentaculos"
	if id_enc != "":
		gestor.registrar_descubrimiento_enciclopedia(id_enc)
		_inicializar_material_hit_flash()

	# Inicializamos el emisor de partículas de burbujas verdes translúcidas para cuando esté envenenado
	_inicializar_particulas_veneno()

	# Conectamos las señales del AreaDeteccion por si un héroe ingresa o sale de su proximidad.
	if area_deteccion:
		if not area_deteccion.body_entered.is_connected(_al_entrar_cuerpo_en_deteccion):
			area_deteccion.body_entered.connect(_al_entrar_cuerpo_en_deteccion)
		if not area_deteccion.body_exited.is_connected(_al_salir_cuerpo_de_deteccion):
			area_deteccion.body_exited.connect(_al_salir_cuerpo_de_deteccion)

	# --- ESPERA DE SINCRONIZACIÓN CON EL SERVIDOR DE NAVEGACIÓN ---
	# Qué hace: Pausa la inicialización de navegación hasta el primer ciclo físico (physics_frame).
	# Para qué sirve:
	#   Evita que el enemigo consulte rutas en el NavigationServer2D antes de que la malla arterial
	#   (RegionNavegacion) esté plenamente registrada y disponible en el mapa 2D del servidor.
	# Cómo funciona:
	#   Al esperar 'await get_tree().physics_frame', garantizamos que las peticiones posteriores de
	#   target_position y get_next_path_position() computen de forma certera los vértices navegables.
	await get_tree().physics_frame

	# Sincronizamos la posición inicial en el agente de navegación:
	_ultima_pos_atascado = global_position
	if agente_navegacion != null:
		agente_navegacion.target_position = global_position

	# Buscamos inmediatamente al héroe vivo más cercano en el escenario al iniciar.
	actualizar_heroe_mas_cercano()

	# Activación de la animación de caminar en bucle si existe AnimationPlayer:
	if animation_player != null:
		if animation_player.has_animation("caminar"):
			animation_player.play("caminar")
		elif animation_player.has_animation("walk"):
			animation_player.play("walk")


# ==============================================================================
# BUCLE DE FÍSICA: _physics_process(delta)
# ==============================================================================
# Qué hace: Se invoca en cada paso fijo de la simulación de física (60 veces por segundo).
# Para qué sirve: Revalúa periódicamente el objetivo más cercano, conduce el desplazamiento
#                 cinemático y respeta la inmovilidad estricta para atacar.
# Cómo funciona:
# 1. Descuenta un temporizador para refrescar la búsqueda del héroe más cercano si el actual murió o no existe.
# 2. Ejecuta la rutina cinemática procesar_movimiento_hacia_objetivo() usando move_and_slide().
# 3. Ejecuta procesar_estado_combate(delta) que congela el ataque si el enemigo está caminando
#    o ejecuta daño periódico al héroe si está detenido en rango.
var _en_crono_visual: bool = false
var _timer_particula_crono: float = 0.0

func _physics_process(delta: float) -> void:
	var g_crono := get_node_or_null("/root/GestorGlobal")
	var en_crono: bool = g_crono != null and g_crono.get("crono_desatada_activa") == true
	if en_crono != _en_crono_visual:
		_en_crono_visual = en_crono
		actualizar_modulacion_estados()
	if en_crono:
		_timer_particula_crono -= delta
		if _timer_particula_crono <= 0.0 and vida_actual > 0.0:
			_timer_particula_crono = randf_range(0.42, 0.70)
			var padre_e := get_parent()
			if padre_e != null:
				var mota := Polygon2D.new()
				mota.polygon = PackedVector2Array([Vector2(-2.2, 0), Vector2(0, -2.2), Vector2(2.2, 0), Vector2(0, 2.2)])
				mota.color = Color(0.52, 0.86, 1.0, 0.72)
				mota.global_position = global_position + Vector2(randf_range(-18.0, 18.0), randf_range(-28.0, -4.0))
				mota.z_index = z_index + 1
				padre_e.add_child(mota)
				var tw_m := mota.create_tween().set_parallel(true)
				tw_m.tween_property(mota, "global_position:y", mota.global_position.y - 14.0, 0.65)
				tw_m.tween_property(mota, "modulate:a", 0.0, 0.65)
				tw_m.chain().tween_callback(mota.queue_free)
		delta *= 0.22
	if animation_player != null:
		animation_player.speed_scale = 0.22 if en_crono else 1.0
	# Paso 1: Procesar efecto de intoxicación celular (Veneno persistente en el tiempo):
	procesar_veneno(delta)

	# Procesar temporizador de Vulnerabilidad Enzimática (Pasiva de Aura):
	if temporizador_vulnerabilidad > 0.0:
		temporizador_vulnerabilidad -= delta
		if temporizador_vulnerabilidad <= 0.0:
			temporizador_vulnerabilidad = 0.0
			esta_vulnerable_enzimatico = false
			if is_instance_valid(_etiqueta_vul_aura):
				_etiqueta_vul_aura.visible = false
			actualizar_modulacion_estados()

	# Procesar temporizador de Reducción de ATK (Corrosión Virulenta de Phagos):
	if temporizador_atk_reducido_phagos > 0.0:
		temporizador_atk_reducido_phagos -= delta
		if temporizador_atk_reducido_phagos <= 0.0:
			temporizador_atk_reducido_phagos = 0.0
			esta_atk_reducido_phagos = false
			factor_reduccion_atk_phagos = 1.0
			if is_instance_valid(_etiqueta_atk_phagos):
				_etiqueta_atk_phagos.visible = false
			actualizar_modulacion_estados()

	# Procesar temporizador de Ralentización (Pasiva de Phagos):
	if temporizador_ralentizacion > 0.0:
		temporizador_ralentizacion -= delta
		if temporizador_ralentizacion <= 0.0:
			temporizador_ralentizacion = 0.0
			esta_ralentizado = false
			factor_ralentizacion = 1.0

	# Paso 2: Procesar estado de aturdimiento (incapacitación física):
	if temporizador_aturdimiento > 0.0:
		temporizador_aturdimiento -= delta
		if temporizador_aturdimiento <= 0.0:
			temporizador_aturdimiento = 0.0
			esta_aturdido = false
			actualizar_modulacion_estados()
			print("[Enemigo] ", name, " se ha recuperado del aturdimiento.")

	# Paso 3: Procesar fuerza cinemática de retroceso (knockback):
	if velocidad_retroceso != Vector2.ZERO:
		velocity = velocidad_retroceso
		velocidad_retroceso = velocidad_retroceso.move_toward(Vector2.ZERO, FRICCION_RETROCESO * delta)
		move_and_slide()
		# Si el patógeno está siendo empujado fuertemente, no procesa la IA de persecución este frame:
		return

	# Si el enemigo está aturdido, no puede perseguir ni atacar:
	if esta_aturdido:
		velocity = Vector2.ZERO
		return

	# Control del temporizador de ataque al Muro (para niveles de defensa como 9 y 10)
	if not atacando_muro_temporal:
		temporizador_ataque_muro -= delta
		if temporizador_ataque_muro <= 0.0:
			var nivel_act = _obtener_escena_actual()
			if nivel_act != null and "muro_defensa" in nivel_act and nivel_act.muro_defensa != null:
				if is_instance_valid(nivel_act.muro_defensa) and nivel_act.muro_defensa.vida_actual > 0.0:
					atacando_muro_temporal = true
					objetivo_actual = nivel_act.muro_defensa
					# Dura atacando el muro entre 5 y 8 segundos
					temporizador_ataque_muro = randf_range(5.0, 8.0)
	else:
		temporizador_ataque_muro -= delta
		if temporizador_ataque_muro <= 0.0:
			atacando_muro_temporal = false
			# Vuelve a atacar héroes brevemente (3.5 a 6.5s) antes de retornar al muro
			if es_nivel_10:
				temporizador_ataque_muro = randf_range(8.0, 14.0)
			else:
				temporizador_ataque_muro = randf_range(3.5, 6.5)
			objetivo_actual = null
			actualizar_heroe_mas_cercano()

	# Refresco periódico de detección del héroe vivo más cercano (si no está atacando el muro):
	# Si el objetivo actual se volvió invisible o ya no es válido, soltar objetivo inmediatamente
	if objetivo_actual != null and not es_objetivo_valido_y_vivo(objetivo_actual):
		objetivo_actual = null
		actualizar_heroe_mas_cercano()

	temporizador_busqueda -= delta
	if temporizador_busqueda <= 0.0 and not atacando_muro_temporal:
		temporizador_busqueda = INTERVALO_BUSQUEDA_OBJETIVO
		# Si no tenemos objetivo o el actual ya no es válido/murió, buscamos uno nuevo en el nivel.
		if objetivo_actual == null or not es_objetivo_valido_y_vivo(objetivo_actual):
			actualizar_heroe_mas_cercano()

	# Paso 5: Desplazamiento cinemático hacia el héroe objetivo con move_and_slide():
	procesar_movimiento_hacia_objetivo()

	# Paso 6: Validación estricta de combate: nadie ataca mientras camina:
	procesar_estado_combate(delta)


# ==============================================================================
# BÚSQUEDA DEL HÉROE MÁS CERCANO: actualizar_heroe_mas_cercano()
# ==============================================================================
# Qué hace: Escanea todos los héroes vivos presentes en la escena y fija como objetivo al de menor distancia.
# Para qué sirve: Permitir que el enemigo persiga al héroe celular más próximo.
# Cómo funciona:
# 1. Obtiene los candidatos a través de múltiples vías: grupo "heroes", ContenedorEscuadron y AreaDeteccion.
# 2. Emplea un bucle 'for' comparando la distancia euclidiana global_position.distance_to() hacia cada uno.
# 3. El héroe vivo con la menor distancia queda asignado a 'objetivo_actual'.
func actualizar_heroe_mas_cercano() -> void:
	var lista_heroes: Array[Node2D] = []

	# Vía 1: Búsqueda por grupo "heroes" en el SceneTree.
	var _arbol_grp_530_1 := get_tree()
	var nodos_grupo: Array[Node] = []
	if _arbol_grp_530_1 != null:
		nodos_grupo = _arbol_grp_530_1.get_nodes_in_group("heroes")
	for nodo in nodos_grupo:
		if nodo is Node2D and es_objetivo_valido_y_vivo(nodo as Node2D):
			lista_heroes.append(nodo as Node2D)

	# Vía 2: Si no están en el grupo, busca dentro del ContenedorEscuadron del nivel de batalla.
	if lista_heroes.is_empty():
		var escena_raiz: Node = _obtener_escena_actual()
		if escena_raiz != null:
			var contenedor: Node = escena_raiz.find_child("ContenedorEscuadron", true, false)
			if contenedor != null:
				for hijo in contenedor.get_children():
					if hijo is Node2D and es_objetivo_valido_y_vivo(hijo as Node2D):
						lista_heroes.append(hijo as Node2D)

	# Vía 3: Consulta de respaldo mediante AreaDeteccion.
	if lista_heroes.is_empty() and area_deteccion != null:
		var cuerpos_en_area: Array[Node2D] = area_deteccion.get_overlapping_bodies()
		for cuerpo in cuerpos_en_area:
			if cuerpo != self and es_objetivo_valido_y_vivo(cuerpo):
				lista_heroes.append(cuerpo)

	# Bucle para encontrar el héroe vivo a menor distancia euclidiana:
	var distancia_minima: float = INF
	var heroe_mas_cercano: Node2D = null

	for heroe in lista_heroes:
		var distancia: float = global_position.distance_to(heroe.global_position)
		if distancia < distancia_minima:
			distancia_minima = distancia
			heroe_mas_cercano = heroe

	# Asignamos el objetivo hallado (o null si no hay héroes vivos en el mapa).
	objetivo_actual = heroe_mas_cercano


# ==============================================================================
# VALIDACIÓN DE OBJETIVO VIVO: es_objetivo_valido_y_vivo(nodo) -> bool
# ==============================================================================
# Qué hace: Verifica si una entidad existe en memoria, no está marcada para destrucción y tiene vida > 0.
# Para qué sirve: Evitar que los enemigos persigan o ataquen héroes ya caídos o referencias nulas.
# Cómo funciona: Comprueba is_instance_valid() y que 'vida_actual' sea estrictamente mayor a 0.0.
func es_objetivo_valido_y_vivo(nodo: Node2D) -> bool:
	if nodo == null or not is_instance_valid(nodo) or nodo.is_queued_for_deletion():
		return false

	if "vida_actual" in nodo:
		if nodo.get("vida_actual") <= 0.0:
			return false

	# Regla de Invisibilidad: Los héroes invisibles no pueden ser tomados como objetivo
	if "esta_invisible" in nodo and nodo.get("esta_invisible") == true:
		return false

	return true


# ==============================================================================
# RUTINA DE PERSECUCIÓN CON NAVEGACIÓN INTELIGENTE: procesar_movimiento_hacia_objetivo()
# ==============================================================================
# Qué hace:
# Conduce la persecución del patógeno hacia el héroe celular objetivo valiéndose
# de los waypoints poligonales del nodo 'AgenteNavegacion'.
#
# Para qué sirve en el contexto del juego:
# Cumple con la Tarea 4 de la Fase 5:
# 1. Permite que el enemigo persiga activamente al héroe más cercano.
# 2. Utiliza get_next_path_position() para sortear y rodear de forma fluida los obstáculos
#    estáticos del lecho arterial (coágulos sanguíneos, abismos y paredes de colisión) sin quedarse
#    trabado ni empujar ciegamente contra ellos.
# 3. Garantiza la regla de parada estricta: al penetrar la distancia de alcance_ataque
#    o cuando el agente termina su navegación respecto al objetivo (target_desired_distance),
#    el patógeno se detiene en seco (velocity = Vector2.ZERO y esta_moviendose = false),
#    habilitando la condición necesaria para que procesar_estado_combate() descuente el temporizador
#    y aplique los zarpazos celulares.
#
# Cómo funciona en Godot 4:
# 1. Validación de objetivo: Si no hay objetivo vivo o válido, frena a cero y apaga el movimiento.
# 2. Sincronización del destino: Se actualiza 'agente_navegacion.target_position = objetivo_actual.global_position'
#    para que el NavigationServer2D trace el camino en tiempo real hacia la posición del héroe.
# 3. Evaluación de parada por rango ofensivo:
#    - Se calcula la distancia euclidiana directa al héroe.
#    - Si distancia <= alcance_ataque (o agente_navegacion.is_navigation_finished()):
#      El enemigo ha alcanzado su posición de ataque. Cancela velocity a Vector2.ZERO y establece esta_moviendose = false.
# 4. Desplazamiento por waypoints:
#    - agente_navegacion.get_next_path_position() suministra las coordenadas del siguiente vértice navegable libre.
#    - global_position.direction_to(siguiente_punto) obtiene el vector normalizado que bordea el obstáculo.
#    - Se multiplica por velocidad_movimiento para alimentar la velocidad cinemática (velocity).
#    - esta_moviendose = true mantiene activo el estado de marcha.
# 5. Orientación visual: Se actualiza sprite_enemigo.flip_h según el sentido horizontal de avance.
# 6. move_and_slide(): Resuelve la traslación física en el entorno 2D.
func procesar_movimiento_hacia_objetivo() -> void:
	# Si no tenemos objetivo o ya no es válido/murió, detenemos el avance inmediatamente:
	if objetivo_actual == null or not es_objetivo_valido_y_vivo(objetivo_actual):
		velocity = Vector2.ZERO
		esta_moviendose = false
		return

	var pos_destino_objetivo: Vector2 = objetivo_actual.global_position
	if objetivo_actual.has_method("obtener_punto_ataque_cercano"):
		pos_destino_objetivo = objetivo_actual.obtener_punto_ataque_cercano(global_position)

	var distancia_al_heroe: float = global_position.distance_to(pos_destino_objetivo)

	# REGLA DE DETENCIÓN ESTRICTA: ¿Estamos dentro del radio de alcance de ataque?
	# Al entrar en rango, frenamos por completo para respetar "Nadie ataca mientras camina".
	var distancia_efectiva_parada: float = alcance_ataque
	if objetivo_actual.has_method("obtener_punto_ataque_cercano"):
		# Para estructuras grandes fijas como el Muro defensivo, permitir detenerse con holgura
		distancia_efectiva_parada = maxf(alcance_ataque, 28.0)

	if distancia_al_heroe <= distancia_efectiva_parada:
		velocity = Vector2.ZERO
		esta_moviendose = false
		return

	var vel_esperada: float = 0.0
	var punto_objetivo_nav: Vector2 = pos_destino_objetivo

	# Si disponemos del nodo AgenteNavegacion, utilizamos la ruta inteligente por NavMesh:
	if agente_navegacion != null:
		# Actualizamos la posición de destino en el agente para seguir la ubicación del héroe o muro:
		var destino_anterior: Vector2 = agente_navegacion.target_position
		if destino_anterior.distance_squared_to(pos_destino_objetivo) > 16.0:
			agente_navegacion.target_position = pos_destino_objetivo

		# Si el agente considera que la navegación al objetivo ya culminó, nos detenemos:
		if agente_navegacion.is_navigation_finished():
			velocity = Vector2.ZERO
			esta_moviendose = false
		else:
			# Obtenemos el siguiente punto intermedio (waypoint) que rodea los obstáculos:
			var siguiente_punto_camino: Vector2 = agente_navegacion.get_next_path_position()
			punto_objetivo_nav = siguiente_punto_camino

			# Calculamos la dirección unitaria hacia el waypoint intermedio:
			var direccion: Vector2 = global_position.direction_to(siguiente_punto_camino)
			if direccion == Vector2.ZERO:
				direccion = global_position.direction_to(pos_destino_objetivo)

			# Asignamos la velocidad cinemática de persecución (afectada por ralentización si aplica):
			var vel_efectiva: float = velocidad_movimiento * (factor_ralentizacion if esta_ralentizado else 1.0)
			var g_v1 := get_node_or_null("/root/GestorGlobal")
			if g_v1 != null and g_v1.get("crono_desatada_activa") == true:
				vel_efectiva *= 0.22
			vel_esperada = vel_efectiva
			velocity = direccion * vel_efectiva
			esta_moviendose = true

			# Orientación gráfica del sprite del patógeno según el sentido de la marcha:
			if sprite_enemigo != null and absf(direccion.x) > 0.12:
				sprite_enemigo.flip_h = direccion.x < 0.0
	else:
		# Modo de respaldo directo (en caso de ausencia del nodo agente de navegación):
		var vel_efectiva: float = velocidad_movimiento * (factor_ralentizacion if esta_ralentizado else 1.0)
		var g_v2 := get_node_or_null("/root/GestorGlobal")
		if g_v2 != null and g_v2.get("crono_desatada_activa") == true:
			vel_efectiva *= 0.22
		vel_esperada = vel_efectiva
		var direccion_directa: Vector2 = global_position.direction_to(pos_destino_objetivo)
		velocity = direccion_directa * vel_efectiva
		esta_moviendose = true

		if sprite_enemigo != null and absf(direccion_directa.x) > 0.12:
			sprite_enemigo.flip_h = direccion_directa.x < 0.0

	# Ejecutamos el desplazamiento cinemático en el motor de físicas de Godot 4:
	move_and_slide()

	# Detección y resolución robusta de atascamiento contra obstáculos y paredes:
	# El umbral de avance es proporcional a la velocidad esperada para no activar falsos tirones en enemigos lentos.
	if esta_moviendose and vel_esperada > 1.0:
		var dt_f: float = maxf(get_physics_process_delta_time(), 0.001)
		var avance: float = global_position.distance_to(_ultima_pos_atascado)
		_ultima_pos_atascado = global_position
		var umbral_avance: float = maxf(0.04, vel_esperada * dt_f * 0.25)
		if avance < umbral_avance:
			_tiempo_atascado_pared += dt_f
			if _tiempo_atascado_pared > 0.28:
				var num_cols: int = get_slide_collision_count()
				if num_cols > 0:
					var normal_prom: Vector2 = Vector2.ZERO
					for i_c in range(num_cols):
						normal_prom += get_slide_collision(i_c).get_normal()
					if normal_prom.length_squared() > 0.001:
						normal_prom = normal_prom.normalized()
					else:
						normal_prom = get_slide_collision(0).get_normal()
					# Empujar alejándolo de la pared o esquina hacia el área transitable
					global_position += normal_prom * 2.5
					var tangente: Vector2 = Vector2(-normal_prom.y, normal_prom.x)
					var hacia_meta: Vector2 = global_position.direction_to(punto_objetivo_nav)
					if hacia_meta.dot(tangente) < 0.0:
						tangente = -tangente
					var peso_normal: float = 0.45 if num_cols >= 2 else 0.25
					velocity = (tangente * (1.0 - peso_normal) + normal_prom * peso_normal).normalized() * vel_esperada
					move_and_slide()
				else:
					# Si no hay colisión directa pero quedó trabado en borde de NavMesh, proyectar al punto navegable más cercano
					var nav_map: RID = get_world_2d().get_navigation_map() if get_world_2d() != null else RID()
					var dir_escape: Vector2 = global_position.direction_to(pos_destino_objetivo)
					if nav_map.is_valid():
						var punto_nav: Vector2 = NavigationServer2D.map_get_closest_point(nav_map, global_position)
						if punto_nav != Vector2.ZERO and global_position.distance_to(punto_nav) > 1.5:
							dir_escape = global_position.direction_to(punto_nav)
					global_position += dir_escape * 2.5
					velocity = dir_escape * vel_esperada
					move_and_slide()

				# Forzar re-cálculo de ruta en el agente de navegación
				if agente_navegacion != null and objetivo_actual != null and is_instance_valid(objetivo_actual):
					agente_navegacion.target_position = pos_destino_objetivo
		else:
			_tiempo_atascado_pared = 0.0
	else:
		_tiempo_atascado_pared = 0.0
		_ultima_pos_atascado = global_position


# ==============================================================================
# RUTINA DE COMBATE E INMOVILIDAD: procesar_estado_combate(delta)
# ==============================================================================
# Qué hace: Implementa de forma estricta la regla: "Nadie ataca mientras camina".
# Para qué sirve: Impedir cualquier acción ofensiva en tránsito; solo se ataca estando inmóvil en destino.
# Cómo funciona:
# 1. Evalúa si el enemigo está completamente inmóvil: `not esta_moviendose` y `velocity == Vector2.ZERO`.
# 2. Si está totalmente quieto:
#    - Si el temporizador de ataque es mayor a 0, descuenta delta.
#    - Al llegar a 0 o menos, activa `listo_para_atacar = true`.
#    - Si el objetivo sigue vivo y dentro de alcance_ataque, ejecuta el daño periódico con ejecutar_ataque().
# 3. Si se encuentra en movimiento (caminando):
#    - `listo_para_atacar` se fuerza a false, bloqueando el ataque.
func procesar_estado_combate(delta: float) -> void:
	var esta_totalmente_inmovil: bool = (not esta_moviendose) and (velocity == Vector2.ZERO)

	if esta_totalmente_inmovil:
		if temporizador_ataque > 0.0:
			temporizador_ataque -= delta
			if temporizador_ataque <= 0.0:
				temporizador_ataque = 0.0
				listo_para_atacar = true
		else:
			listo_para_atacar = true

		# TAREA 3: Cuando está quieto, con enfriamiento listo y un objetivo en rango, ataca al héroe o muro periódicamente.
		if listo_para_atacar and objetivo_actual != null and es_objetivo_valido_y_vivo(objetivo_actual):
			var pos_obj: Vector2 = objetivo_actual.global_position
			if objetivo_actual.has_method("obtener_punto_ataque_cercano"):
				pos_obj = objetivo_actual.obtener_punto_ataque_cercano(global_position)
			var distancia: float = global_position.distance_to(pos_obj)
			if distancia <= (alcance_ataque + 16.0): # Margen de contacto
				ejecutar_ataque()
	else:
		# REGLA ESTRICTA DE DISEÑO: Mientras camina, nadie ataca.
		listo_para_atacar = false


# ==============================================================================
# ACCIÓN OFENSIVA: ejecutar_ataque()
# ==============================================================================
# Qué hace: Ejecuta el ataque sobre el héroe objetivo infligiendo daño periódico a su barra de vida.
# Para qué sirve: Reducir la salud de los héroes celulares según las reglas de combate.
# Cómo funciona:
# 1. Comprueba listo_para_atacar e inmovilidad estricta.
# 2. Llama a recibir_dano(poder_ataque) en el héroe objetivo.
# 3. Emite la señal de ataque_ejecutado y reinicia el temporizador de enfriamiento.
func ejecutar_ataque() -> bool:
	# Validación de seguridad estricta: sólo se ataca estando completamente quieto y con cooldown listo.
	if not listo_para_atacar or esta_moviendose or velocity != Vector2.ZERO:
		return false

	if objetivo_actual == null or not es_objetivo_valido_y_vivo(objetivo_actual):
		return false

	# Infligimos daño directamente llamando a recibir_dano() en el héroe objetivo:
	if objetivo_actual.has_method("recibir_dano"):
		if "ultimo_atacante" in objetivo_actual:
			objetivo_actual.ultimo_atacante = self
		objetivo_actual.recibir_dano(poder_ataque)

	# Emitimos la señal de ataque ejecutado.
	ataque_ejecutado.emit(poder_ataque, global_position)

	# Reiniciamos el tiempo de espera entre ataques sucesivos (enfriamiento).
	temporizador_ataque = tiempo_entre_ataques
	listo_para_atacar = false

	return true


# ==============================================================================
# RECEPCIÓN DE DAÑO: recibir_dano(cantidad)
# ==============================================================================
# Qué hace: Reduce la salud actual de este enemigo en función del impacto recibido y su defensa.
# Para qué sirve: Permitir que los ataques de los héroes eliminen a los patógenos invasores.
# Cómo funciona:
# 1. Aplica mitigación de defensa matemática básica (mínimo 1 punto de daño para evitar inmunidad total).
# 2. Resta el daño a vida_actual y actualiza la barra gráfica de vida ($BarraVida).
# 3. Si la vida llega a cero o menos, emite enemigo_muerto y llama a queue_free() para eliminar la entidad.
func recibir_dano(cantidad: float, atacante_heroe = null) -> void:
	# Evita procesar daño, drops, XP o conteo de bajas si el enemigo ya murió en este frame.
	if vida_actual <= 0.0 or is_queued_for_deletion():
		return

	if atacante_heroe != null and is_instance_valid(atacante_heroe):
		ultimo_heroe_atacante = atacante_heroe
	else:
		ultimo_heroe_atacante = null

	var dano_base: float = cantidad
	var es_critico_vulnerabilidad: bool = false

	# Pasiva de Aura "Catálisis Acelerada":
	# Si el enemigo está marcado con Vulnerabilidad Enzimática y el atacante es Lyra o Phagos:
	if esta_vulnerable_enzimatico and ultimo_heroe_atacante != null and is_instance_valid(ultimo_heroe_atacante):
		var nombre_atacante: String = ""
		if "nombre_heroe" in ultimo_heroe_atacante:
			nombre_atacante = str(ultimo_heroe_atacante.get("nombre_heroe")).to_lower()
		elif "name" in ultimo_heroe_atacante:
			nombre_atacante = str(ultimo_heroe_atacante.name).to_lower()

		if ("lyra" in nombre_atacante) or ("phagos" in nombre_atacante):
			dano_base *= 1.15 # +15% de daño crítico
			es_critico_vulnerabilidad = true

	var dano_efectivo: float = max(1.0, dano_base - defensa)
	vida_actual -= dano_efectivo

	# En el Nivel 1, el primer enemigo no puede bajar de 1 HP hasta que aparezcan los otros 2 enemigos y el tutorial de objetivo
	var escena_lvl_n1 = _obtener_escena_actual()
	if escena_lvl_n1 != null and escena_lvl_n1.get("es_primer_nivel") == true and escena_lvl_n1.get("_nivel1_tutorial_objetivo_mostrado") != true:
		var tutorial_activo_n1: bool = (not escena_lvl_n1.has_method("_debe_mostrar_tutorial_historia")) or bool(escena_lvl_n1.call("_debe_mostrar_tutorial_historia"))
		if tutorial_activo_n1:
			vida_actual = maxf(1.0, vida_actual)

	# Otorgar experiencia menor al combatir enemigos antes de eliminarlos
	if vida_actual > 0.0 and atacante_heroe != null and is_instance_valid(atacante_heroe):
		var ahora_xp_ms: int = Time.get_ticks_msec()
		if ahora_xp_ms - _ultimo_xp_combate_ms >= 1400:
			_ultimo_xp_combate_ms = ahora_xp_ms
			var xp_combate: int = 2 if es_jefe else 1
			_otorgar_experiencia_combate(atacante_heroe, xp_combate)

	# Emitimos la señal de daño recibido para retroalimentación visual o numérica.
	dano_recibido.emit(vida_actual, dano_efectivo)

	# Refrescamos el indicador visual de salud en pantalla.
	actualizar_interfaz_visual()

	# Ejecutamos el Destello de Impacto (Hit Flash)
	ejecutar_destello_impacto(Color(1.8, 1.2, 0.4) if es_critico_vulnerabilidad else Color.WHITE)

	# Ejecutamos el Número Flotante de Daño (dorado brillante para crítico)
	mostrar_numero_dano_flotante(dano_efectivo, Color(1.3, 0.9, 0.2) if es_critico_vulnerabilidad else Color(1.0, 0.95, 0.9))

	# Condicional de muerte: si la salud se agota por completo.
	if vida_actual <= 0.0:
		vida_actual = 0.0
		# Desactivamos colisión inmediatamente y retiramos del grupo para evitar detección residual
		collision_layer = 0
		collision_mask = 0
		if is_in_group("enemigos"):
			remove_from_group("enemigos")
		# Tarea 4 (Fase 10): Procesamiento de Drops de Materiales según Rareza al morir:
		procesar_drop_materiales()

		# Notificar eliminación al héroe atacante para activar efectos al matar (ej. Invisibilidad de Asesinos, Cosecha Desatada)
		if ultimo_heroe_atacante != null and is_instance_valid(ultimo_heroe_atacante):
			if ultimo_heroe_atacante.has_method("notificar_enemigo_eliminado"):
				ultimo_heroe_atacante.notificar_enemigo_eliminado(self)

		# Evolución Pasiva 1 de Lyra (Virulencia en Cadena): al morir envenenado, deja nube de gas si está desbloqueada
		if esta_envenenado and GestorGlobal != null and GestorGlobal.has_method("esta_evolucion_habilidad_activa") and GestorGlobal.esta_evolucion_habilidad_activa("lyra", "pasiva_1"):
			_propagar_virulencia_en_cadena()

		# Evolución Pasiva 2 de Aura (Catálisis Enzimática): al morir vulnerable, reduce enfriamiento de héroes si está desbloqueada
		if esta_vulnerable_enzimatico and GestorGlobal != null and GestorGlobal.has_method("esta_evolucion_habilidad_activa") and GestorGlobal.esta_evolucion_habilidad_activa("dendritica", "pasiva_2"):
			_activar_reduccion_cd_catalisis()

		# Sifón de Toxina Celular (Legendario Universal): si muere con Veneno, Vulnerabilidad Enzimática o Quemadura, cura al portador
		var esta_quemado_sup: bool = get_node_or_null("EfectoQuemaduraEnemigo") != null
		if esta_envenenado or esta_vulnerable_enzimatico or esta_quemado_sup:
			var _arbol_grp_910_2 := get_tree()
			var _nodos_grp_910_2: Array[Node] = []
			if _arbol_grp_910_2 != null:
				_nodos_grp_910_2 = _arbol_grp_910_2.get_nodes_in_group("heroes")
			for h in _nodos_grp_910_2:
				if h != null and is_instance_valid(h) and not h.is_queued_for_deletion():
					if "vida_actual" in h and float(h.vida_actual) <= 0.0:
						continue
					if "bono_sifon_estados_al_matar" in h and float(h.bono_sifon_estados_al_matar) > 0.0:
						if h.has_method("curar_vida"):
							h.curar_vida(float(h.bono_sifon_estados_al_matar))

		# Otorgar experiencia al héroe que eliminó a este enemigo:
		_otorgar_experiencia_a_asesino()

		# Si este enemigo estaba marcado manualmente como objetivo en el GestorGlobal, limpiamos la selección
		var gestor = get_node_or_null("/root/GestorGlobal")
		if gestor != null and "objetivo_enemigo_marcado" in gestor:
			if gestor.objetivo_enemigo_marcado == self:
				gestor.limpiar_objetivo_marcado()

		enemigo_muerto.emit(self)
		# queue_free() solicita a Godot liberar y destruir este nodo de la memoria de forma segura.
		queue_free()


## Detección de clic o toque directo sobre el cuerpo del enemigo para marcarlo como objetivo prioritario
func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		# Si hay un héroe seleccionado actualmente para moverlo, no se puede seleccionar un enemigo
		var nivel_actual = _obtener_escena_actual()
		if nivel_actual != null and "heroe_seleccionado" in nivel_actual and nivel_actual.heroe_seleccionado != null:
			return

		var gestor = get_node_or_null("/root/GestorGlobal")
		if gestor != null and "fijar_objetivo_marcado" in gestor:
			if gestor.objetivo_enemigo_marcado == self:
				# Si ya estaba marcado, un segundo clic lo desmarca
				gestor.limpiar_objetivo_marcado()
			else:
				gestor.fijar_objetivo_marcado(self)
		get_viewport().set_input_as_handled()


## Activa o desactiva visualmente el indicador rojo de objetivo manual
func establecer_marcado_como_objetivo(marcado: bool) -> void:
	esta_marcado_como_objetivo = marcado
	if circulo_objetivo_rojo != null:
		circulo_objetivo_rojo.visible = marcado


## Inicializa la flecha roja indicadora de objetivo manual por encima del enemigo
func _inicializar_circulo_objetivo_rojo() -> void:
	if circulo_objetivo_rojo == null:
		var script_flecha = load("res://scripts/Efectos/FlechaObjetivoRojo.gd")
		if script_flecha != null:
			circulo_objetivo_rojo = script_flecha.new()
		else:
			circulo_objetivo_rojo = Node2D.new()
		circulo_objetivo_rojo.name = "FlechaObjetivoRojo"
		add_child(circulo_objetivo_rojo)

	# Calcular altura por encima del enemigo
	var altura: float = -34.0
	if colision_circular != null and colision_circular.shape is CircleShape2D:
		altura = -abs((colision_circular.shape as CircleShape2D).radius * 1.5) - 12.0
	elif sprite_enemigo != null and sprite_enemigo.texture != null:
		var alto_sprite: float = (sprite_enemigo.texture.get_height() / float(max(1, sprite_enemigo.vframes))) * sprite_enemigo.scale.y
		altura = -alto_sprite - 8.0

	if circulo_objetivo_rojo.has_method("configurar_altura"):
		circulo_objetivo_rojo.configurar_altura(altura)

	circulo_objetivo_rojo.visible = esta_marcado_como_objetivo


## Inicializa el ShaderMaterial para el destello blanco puro de impacto
func _inicializar_material_hit_flash() -> void:
	if sprite_enemigo == null:
		return
	var ruta_shader: String = "res://shaders/hit_flash.gdshader"
	if ResourceLoader.exists(ruta_shader):
		material_hit_flash = ShaderMaterial.new()
		material_hit_flash.shader = load(ruta_shader)
		material_hit_flash.set_shader_parameter("destello_activo", false)
		material_hit_flash.set_shader_parameter("color_destello", Vector4(1.0, 1.0, 1.0, 1.0))
		sprite_enemigo.material = material_hit_flash


## Activa el destello visual blanco de impacto durante 0.09s
func ejecutar_destello_impacto(color_destello: Color = Color.WHITE, duracion: float = 0.09) -> void:
	if sprite_enemigo == null:
		return

	if tween_hit_flash and tween_hit_flash.is_valid():
		tween_hit_flash.kill()

	if material_hit_flash != null:
		material_hit_flash.set_shader_parameter("destello_activo", true)
		material_hit_flash.set_shader_parameter("color_destello", Vector4(color_destello.r, color_destello.g, color_destello.b, 1.0))

		tween_hit_flash = create_tween()
		tween_hit_flash.tween_interval(duracion)
		tween_hit_flash.tween_callback(func():
			if material_hit_flash != null:
				material_hit_flash.set_shader_parameter("destello_activo", false)
		)
	else:
		# Respaldo visual mediante modulación si el shader no estuviera disponible
		sprite_enemigo.modulate = Color(2.5, 2.5, 2.5, 1.0)
		tween_hit_flash = create_tween()
		tween_hit_flash.tween_property(sprite_enemigo, "modulate", Color.WHITE, duracion)


## Genera un número flotante emergente sobre la cabeza del enemigo indicando el daño recibido
func mostrar_numero_dano_flotante(cantidad: float, color_numero: Color = Color(1.0, 0.95, 0.9), prefijo: String = "") -> void:
	var escena_raiz = _obtener_escena_actual()
	if escena_raiz == null:
		return

	var contenedor: Node = escena_raiz.get_node_or_null("Entidades")
	if contenedor == null:
		contenedor = escena_raiz

	var script_numero = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
	if script_numero != null and script_numero.has_method("crear_numero"):
		# Posición sobre la cabeza del enemigo (global_position + offset Y)
		var pos_cabeza: Vector2 = global_position + Vector2(0.0, -22.0)
		script_numero.crear_numero(contenedor, pos_cabeza, cantidad, color_numero, prefijo)


func _otorgar_experiencia_combate(atacante: Variant, cantidad_xp: int) -> void:
	if cantidad_xp <= 0 or not is_instance_valid(atacante):
		return
	var id_heroe: String = ""
	if "id_heroe" in atacante:
		id_heroe = str(atacante.id_heroe)
	elif "nombre_heroe" in atacante:
		var n: String = str(atacante.nombre_heroe).to_lower()
		if n.contains("lyra"):
			id_heroe = "lyra"
		elif n.contains("phagos"):
			id_heroe = "macrofago"
		elif n.contains("aura"):
			id_heroe = "dendritica"
	if id_heroe == "":
		return
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("otorgar_experiencia_a_heroe"):
		gestor.otorgar_experiencia_a_heroe(id_heroe, cantidad_xp)


## Otorga experiencia por eliminación de este patógeno
func _otorgar_experiencia_a_asesino() -> void:
	if experiencia_al_morir <= 0:
		return

	var id_heroe_asesino: String = ""
	if ultimo_heroe_atacante != null and is_instance_valid(ultimo_heroe_atacante):
		if "id_heroe" in ultimo_heroe_atacante:
			id_heroe_asesino = str(ultimo_heroe_atacante.id_heroe)
		elif "nombre_heroe" in ultimo_heroe_atacante:
			var n: String = str(ultimo_heroe_atacante.nombre_heroe).to_lower()
			if n.contains("lyra"):
				id_heroe_asesino = "lyra"
			elif n.contains("phagos"):
				id_heroe_asesino = "macrofago"
			elif n.contains("aura"):
				id_heroe_asesino = "dendritica"

	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("otorgar_experiencia_a_heroe"):
		if id_heroe_asesino != "":
			gestor.otorgar_experiencia_a_heroe(id_heroe_asesino, experiencia_al_morir)
			print("[Enemigo] %s eliminado por '%s'. Otorgando %d XP." % [name, id_heroe_asesino, experiencia_al_morir])
			if id_heroe_asesino == "lyra" and gestor.has_method("registrar_baja_por_lyra"):
				gestor.registrar_baja_por_lyra()
		elif gestor.has_method("otorgar_experiencia_escuadron"):
			# Si murió por veneno ambiental o no se identificó atacante directo, repartir
			var xp_repartida: int = max(1, int(round(float(experiencia_al_morir) / 3.0)))
			gestor.otorgar_experiencia_escuadron(xp_repartida)


# ==============================================================================
# SISTEMA DE DROPS DE ENEMIGOS Y RECOMPENSAS (FASE 11)
# ==============================================================================
# Qué hace:
# Calcula la probabilidad configurable de drops al ser derrotado (salud <= 0)
# e instanciar en el mapa arterial los coleccionables visuales correspondientes:
# 1. Materiales de Mejora Celular (Biomasa, Enzima, Plásmido, Cromosoma):
#    - Con mayor frecuencia según 'probabilidad_drop_material'.
#    - Suma automáticamente al inventario persistente 'GlobalInventory' al ser recolectado.
# 2. Artefactos Directos Equipables (Item.gd):
#    - Probabilidad aleatoria configurada con tabla estricta de rarezas:
#      * Común: 70% (0.00 <= tirada < 0.70)
#      * Raro: 20% (0.70 <= tirada < 0.90)
#      * Épico: 8% (0.90 <= tirada < 0.98)
#      * Legendario: 2% (0.98 <= tirada <= 1.00)
#    - Se instancian visualmente con su halo cromático en el mapa y al contacto
#      se registran en el inventario global persistente del jugador.
#
# Para qué sirve en el contexto del juego:
# Recompensar al jugador en combate real y alimentar el menú de Equipamiento con
# artefactos y componentes moleculares listos para equipar o subir de nivel (1-10).
#
# Cómo funciona en Godot 4:
# 1. Ejecuta tiradas independientes mediante 'randf()' contra las probabilidades exportadas.
# 2. Si se activa un drop de material:
#    - Determina la rareza del material mediante FabricaDeDrops.calcular_rareza_material_aleatoria().
#    - Calcula una cantidad coherente (1 a 4 unidades).
#    - Instancia 'escena_recompensa_drop' en el contenedor del nivel o escenario.
#    - Configura el drop visual con 'configurar_como_material(rareza, cantidad)'.
# 3. Si se activa un drop de artefacto directo:
#    - Calcula la rareza según la tabla estricta (Común 70%, Raro 20%, Épico 8%, Legendario 2%).
#    - Fabrica una nueva instancia de 'Item.gd' mediante 'FabricaDeDrops.crear_artefacto_aleatorio(rareza)'.
#    - Instancia 'escena_recompensa_drop' ligeramente desplazado para que no se superponga.
#    - Configura el drop visual con 'configurar_como_artefacto(item)'.
# 4. Los drops en el mapa son recogidos al contacto por cualquier héroe celular (Capa 2).
func procesar_drop_materiales() -> void:
	var punto_muerte: Vector2 = global_position
	var contenedor_mundo: Node = get_parent()
	if contenedor_mundo == null:
		contenedor_mundo = _obtener_escena_actual()

	var inventario_global: Node = get_node_or_null("/root/GlobalInventory")

	# --------------------------------------------------------------------------
	# RECOMPENSA 1: SOLTAR ARTEFACTO ALEATORIO SEGÚN LA RAREZA DEL MUNDO ACTUAL
	# --------------------------------------------------------------------------
	if randf() <= probabilidad_drop_artefacto:
		var num_nivel: int = 1
		var nivel_escena = _obtener_escena_actual()
		if nivel_escena != null and "numero_nivel_actual" in nivel_escena:
			num_nivel = int(nivel_escena.numero_nivel_actual)

		var rareza_art: Item.Rareza = FabricaDeDrops.calcular_rareza_artefacto_aleatoria(num_nivel)
		var nuevo_artefacto: Item = FabricaDeDrops.crear_artefacto_aleatorio(rareza_art)

		var offset_artefacto: Vector2 = Vector2(randf_range(-12.0, 12.0), randf_range(-8.0, 8.0))
		_instanciar_drop_en_mapa(punto_muerte + offset_artefacto, func(drop: RecompensaDrop):
			drop.configurar_como_artefacto(nuevo_artefacto)
		)
		print("[Enemigo] ¡DROP de ", name, "! '%s' (%s)" % [
			nuevo_artefacto.nombre,
			nuevo_artefacto.obtener_texto_rareza()
		])

	# --------------------------------------------------------------------------
	# RECOMPENSA 2: MONEDA DEL JUEGO (CHISPAS DE ATP) CON PROBABILIDAD MEDIA-ALTA (~65%)
	# --------------------------------------------------------------------------
	var tirada_moneda: float = randf()
	if tirada_moneda <= 0.45:
		var cantidad_atp: int = randi_range(8, 20)
		var offset_moneda: Vector2 = Vector2(randf_range(-16.0, 16.0), randf_range(-10.0, 10.0))
		_instanciar_drop_en_mapa(punto_muerte + offset_moneda, func(drop: RecompensaDrop):
			drop.configurar_como_moneda(cantidad_atp)
		)
		print("[Enemigo] ¡DROP DE MONEDA ATP (+%d) generado de %s!" % [cantidad_atp, name])


# ==============================================================================
# INSTANCIADOR VISUAL DE DROPS EN EL ESCENARIO: _instanciar_drop_en_mapa(...)
# ==============================================================================
# Qué hace: Crea y añade al árbol de escena la entidad de RecompensaDrop.
# Para qué sirve: Desacoplar la creación física y visual de la lógica matemática del enemigo.
# Cómo funciona:
# 1. Comprueba si 'escena_recompensa_drop' es válida; si no, instancia la clase RecompensaDrop por código.
# 2. Asigna su posición global inicial.
# 3. Lo añade al contenedor de Entidades o al nivel actual para que persista tras la muerte del enemigo.
# 4. Invoca la función de configuración (material o artefacto).
func _instanciar_drop_en_mapa(posicion_spawn: Vector2, configurador: Callable) -> void:
	var instancia_drop: RecompensaDrop = null

	if escena_recompensa_drop != null:
		instancia_drop = escena_recompensa_drop.instantiate() as RecompensaDrop
	else:
		instancia_drop = RecompensaDrop.new()

	if instancia_drop == null:
		return

	# Asignamos posición global en el mapa arterial:
	instancia_drop.global_position = posicion_spawn

	# Buscamos un contenedor persistente que no sea destruido con este enemigo:
	var destino_padre: Node = null
	var escena_raiz: Node = _obtener_escena_actual()
	if escena_raiz != null:
		var contenedor_entidades: Node = escena_raiz.find_child("Entidades", true, false)
		if contenedor_entidades != null:
			destino_padre = contenedor_entidades
		else:
			destino_padre = escena_raiz
	else:
		destino_padre = get_parent()

	if destino_padre != null:
		destino_padre.call_deferred("add_child", instancia_drop)
		# Ejecutamos la configuración de propiedades una vez que el drop está preparado:
		configurador.call(instancia_drop)


# ==============================================================================
# DETECCIÓN DE ÁREA: MÉTODOS DE ESCUCHA DE SEÑALES
# ==============================================================================
# Qué hace: Detecta cuerpos que ingresan o salen del rango sensorial de AreaDeteccion.
# Para qué sirve: Percibir la cercanía de héroes dinámicamente si entran al radio de detección.
# Cómo funciona: Se disparan automáticamente por las conexiones de señales body_entered y body_exited.

func _al_entrar_cuerpo_en_deteccion(cuerpo: Node2D) -> void:
	if cuerpo != self and es_objetivo_valido_y_vivo(cuerpo) and cuerpo.has_method("ordenar_movimiento_a"):
		if objetivo_actual == null or not es_objetivo_valido_y_vivo(objetivo_actual):
			objetivo_actual = cuerpo

func _al_salir_cuerpo_de_deteccion(cuerpo: Node2D) -> void:
	# REGLA DE OBJETIVO FIJO: El enemigo no cambia de objetivo aunque este salga del área de detección.
	# Persigue y mantiene fijado a su objetivo hasta que este muera o el propio enemigo muera.
	if cuerpo == objetivo_actual and not es_objetivo_valido_y_vivo(objetivo_actual):
		actualizar_heroe_mas_cercano()


# ==============================================================================
## Restaura una cantidad de vida al enemigo (usado por aliados de soporte como Nexo Ígneo)
func curar(cantidad: float) -> void:
	if vida_actual <= 0.0 or not is_inside_tree():
		return
	vida_actual = minf(vida_maxima, vida_actual + cantidad)
	actualizar_interfaz_visual()
	mostrar_numero_dano_flotante(cantidad, Color(0.3, 2.4, 0.6), "+")
	
	# Reproduce la animación visual de sanación (destello, pulso, halo en suelo y cruces flotantes)
	var script_anim = load("res://scripts/Efectos/AnimacionCuracionEnemigo.gd")
	if script_anim != null and script_anim.has_method("aplicar_a_enemigo"):
		script_anim.aplicar_a_enemigo(self, cantidad)

# FUNCIÓN AUXILIAR: actualizar_interfaz_visual()
# ==============================================================================
# Qué hace: Refresca el estado visual del nodo ProgressBar ($BarraVida).
# Para qué sirve: Mantener sincronizada la interfaz flotante sobre el enemigo con su vida real.
# Cómo funciona: Modifica max_value y value de la barra según las variables locales.
func actualizar_interfaz_visual() -> void:
	if barra_vida != null:
		barra_vida.max_value = vida_maxima
		barra_vida.value = vida_actual


# ==============================================================================
# SISTEMA DE ESTADOS ALTERADOS (CONTROL DE MASAS Y VENENO)
# ==============================================================================

# ==============================================================================
# EMPUJE CINEMÁTICO: aplicar_retroceso(vector_empuje)
# ==============================================================================
# Qué hace:
# Imprime una fuerza vectorial instantánea que empuja hacia atrás al patógeno.
#
# Para qué sirve en el contexto del juego:
# Cumple con la mecánica de Lyra: cada 3er ataque de ballesta aplica retroceso (knockback).
#
# Cómo funciona:
# Asigna la velocidad recibida a 'velocidad_retroceso', la cual se resolverá y desacelerará
# por fricción en el bucle de física de _physics_process().
func aplicar_retroceso(vector_empuje: Vector2) -> void:
	# Los Jefes son completamente inmunes a fuerzas de retroceso/empuje
	if es_jefe:
		return
	velocidad_retroceso = vector_empuje
	print("[Enemigo] ", name, " recibió retroceso cinemático: ", vector_empuje)


# ==============================================================================
# INCAPACITACIÓN TEMPORAL: aplicar_aturdimiento(duracion)
# ==============================================================================
# Qué hace:
# Paraliza al enemigo durante un periodo de tiempo determinado, impidiéndole moverse o atacar.
#
# Para qué sirve en el contexto del juego:
# Cumple con la pasiva de Lyra en modo ballesta (aturdimiento breve cada 3er impacto a distancia).
#
# Cómo funciona:
# 1. Establece 'temporizador_aturdimiento' al valor recibido (o lo extiende si ya estaba aturdido).
# 2. Marca 'esta_aturdido = true' y detiene la velocidad cinemática.
# 3. Invoca 'actualizar_modulacion_estados()' para aplicar una retroalimentación cromática amarilla.
func aplicar_aturdimiento(duracion: float) -> void:
	temporizador_aturdimiento = max(temporizador_aturdimiento, duracion)
	esta_aturdido = true
	velocity = Vector2.ZERO
	actualizar_modulacion_estados()
	print("[Enemigo] ¡", name, " ha sido ATURDIDO por ", duracion, " s!")


# ==============================================================================
# INTOXICACIÓN CELULAR: aplicar_veneno(dano_total, duracion)
# ==============================================================================
# Qué hace:
# Aplica un estado de veneno biológico que inflige daño continuo con el paso de los segundos (DoT).
#
# Para qué sirve en el contexto del juego:
# Cumple con la pasiva de Lyra: cada 3er golpe de daga cuerpo a cuerpo envenena al enemigo,
# y durante el modo 'Desatada', TODOS sus ataques aplican esta intoxicación.
#
# Cómo funciona:
# 1. Calcula la cadencia de daño por segundo: 'dano_total / duracion'.
# 2. Actualiza 'temporizador_veneno' al tiempo estipulado.
# 3. Marca 'esta_envenenado = true' y actualiza la apariencia visual tóxica (tinte verde/ácido).
func aplicar_veneno(dano_total: float, duracion: float) -> void:
	if duracion <= 0.0:
		return
	dano_veneno_por_segundo = dano_total / duracion
	temporizador_veneno = duracion
	temporizador_tick_veneno = INTERVALO_TICK_VENENO
	esta_envenenado = true
	actualizar_modulacion_estados()
	if GestorGlobal != null and GestorGlobal.has_method("registrar_enemigo_envenenado"):
		GestorGlobal.registrar_enemigo_envenenado(self)
	print("[Enemigo] ¡", name, " ha sido ENVENENADO! Daño total: ", dano_total, " durante ", duracion, " s.")


# ==============================================================================
# PROCESAMIENTO DE TOXINAS: procesar_veneno(delta)
# ==============================================================================
# Qué hace:
# Descuenta el temporizador de veneno y aplica pulsos periódicos de daño cada 0.5 segundos.
#
# Para qué sirve:
# Simular el desgaste celular de la toxina sin saturar el motor con daño en cada micro-frame.
#
# Cómo funciona:
# 1. Si 'temporizador_veneno > 0.0', descuenta delta.
# 2. Descuenta 'temporizador_tick_veneno'; al agotarse, resta daño llamando a recibir_dano().
# 3. Al expirar el veneno, apaga la bandera y restaura el color normal.
func procesar_veneno(delta: float) -> void:
	if temporizador_veneno > 0.0:
		temporizador_veneno -= delta
		temporizador_tick_veneno -= delta
		
		# Cada tick regular (0.5 s), se aplica la fracción proporcional de daño:
		if temporizador_tick_veneno <= 0.0:
			temporizador_tick_veneno = INTERVALO_TICK_VENENO
			var dano_tick: float = dano_veneno_por_segundo * INTERVALO_TICK_VENENO
			recibir_dano(dano_tick)
		
		# Cuando la duración total del veneno expira:
		if temporizador_veneno <= 0.0:
			temporizador_veneno = 0.0
			esta_envenenado = false
			actualizar_modulacion_estados()
			if GestorGlobal != null and GestorGlobal.has_method("desregistrar_enemigo_envenenado"):
				GestorGlobal.desregistrar_enemigo_envenenado(self)
			print("[Enemigo] El efecto de veneno en ", name, " ha finalizado.")


func _exit_tree() -> void:
	if esta_envenenado and GestorGlobal != null and GestorGlobal.has_method("desregistrar_enemigo_envenenado"):
		GestorGlobal.desregistrar_enemigo_envenenado(self)


# ==============================================================================
# RETROALIMENTACIÓN VISUAL DE ESTADOS: actualizar_modulacion_estados()
# ==============================================================================
# Qué hace:
# Ajusta el color / tinte de modulación del sprite del enemigo según los estados alterados activos.
#
# Para qué sirve:
# Dar claridad visual inmediata al jugador de si el enemigo está envenenado (verde ácido),
# aturdido (amarillo brillante) o en su estado normal.
#
# Cómo funciona:
# Evalúa las banderas 'esta_aturdido' y 'esta_envenenado' y asigna un 'Color' modulador al sprite.
func actualizar_modulacion_estados() -> void:
	# Control de emisión de burbujas de veneno
	if particulas_veneno != null:
		particulas_veneno.emitting = esta_envenenado

	if sprite_enemigo == null:
		return

	if esta_aturdido and esta_envenenado:
		# Mezcla amarillo-verdosa si coinciden ambos efectos:
		sprite_enemigo.modulate = Color(0.95, 1.25, 0.65, 1.0)
	elif esta_aturdido:
		# Tinte dorado/ámbar brillante para reflejar el aturdimiento físico:
		sprite_enemigo.modulate = Color(1.4, 1.3, 0.3, 1.0)
	elif esta_envenenado:
		# Tinte verde claro suave translúcido/celular sin opacar ni perder el color original:
		sprite_enemigo.modulate = Color(0.72, 1.18, 0.75, 1.0)
	elif esta_vulnerable_enzimatico:
		# Contorno y tinte naranja brillante distintivo que denota la Vulnerabilidad Enzimática:
		sprite_enemigo.modulate = Color(1.4, 0.9, 0.5, 1.0)
		var mat_vuln := ShaderMaterial.new()
		mat_vuln.shader = load("res://shaders/aura_desatada.gdshader")
		mat_vuln.set_shader_parameter("color_aura", Color(1.0, 0.08, 0.12, 1.0))
		mat_vuln.set_shader_parameter("grosor_min", 2.0)
		mat_vuln.set_shader_parameter("grosor_max", 4.0)
		mat_vuln.set_shader_parameter("velocidad_pulso", 12.0)
		mat_vuln.set_shader_parameter("intensidad_brillo", 2.6)
		sprite_enemigo.material = mat_vuln
	else:
		# Restauración a su color original natural (o tinte temporal azul-violeta si Crono-Desatada está activa):
		sprite_enemigo.modulate = Color(0.62, 0.78, 1.28, 1.0) if _en_crono_visual else Color.WHITE
		sprite_enemigo.material = null


## Aplica la marca de Vulnerabilidad Enzimática (Catálisis Acelerada de Aura)
func aplicar_vulnerabilidad_enzimatica(duracion: float = 4.0) -> void:
	esta_vulnerable_enzimatico = true
	temporizador_vulnerabilidad = duracion
	actualizar_modulacion_estados()
	_asegurar_indicador_vul_aura()
	if is_instance_valid(_etiqueta_vul_aura):
		_etiqueta_vul_aura.visible = true


func _asegurar_indicador_vul_aura() -> void:
	if is_instance_valid(_etiqueta_vul_aura):
		return
	var cont := Node2D.new()
	cont.name = "IndicadorVulAura"
	cont.position = Vector2(0.0, -48.0)
	cont.z_index = 30
	var flecha := Polygon2D.new()
	flecha.polygon = PackedVector2Array([
		Vector2(-18.0, -8.0),
		Vector2(-8.0, -8.0),
		Vector2(-8.0, -1.0),
		Vector2(-3.0, -1.0),
		Vector2(-13.0, 10.0),
		Vector2(-23.0, -1.0),
		Vector2(-18.0, -1.0)
	])
	flecha.color = Color(1.0, 0.20, 0.20, 1.0)
	cont.add_child(flecha)
	var lbl := Label.new()
	lbl.text = "VUL"
	lbl.position = Vector2(-1.0, -10.0)
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.25, 0.25, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.0, 0.0, 1.0))
	lbl.add_theme_constant_override("outline_size", 4)
	cont.add_child(lbl)
	add_child(cont)
	_etiqueta_vul_aura = cont


## Aplica reducción de daño temporal (Corrosión Virulenta de Phagos) con aura amarilla (shader) y etiqueta ↓ ATK
func aplicar_reduccion_dano_phagos(duracion: float = 4.0, factor: float = 0.65) -> void:
	esta_atk_reducido_phagos = true
	temporizador_atk_reducido_phagos = maxf(temporizador_atk_reducido_phagos, duracion)
	factor_reduccion_atk_phagos = clampf(factor, 0.25, 0.95)
	_asegurar_indicadores_atk_phagos()
	if is_instance_valid(_etiqueta_atk_phagos):
		_etiqueta_atk_phagos.visible = true
	if sprite_enemigo != null and is_instance_valid(sprite_enemigo):
		var mat_atk := ShaderMaterial.new()
		mat_atk.shader = load("res://shaders/aura_desatada.gdshader")
		mat_atk.set_shader_parameter("color_aura", Color(1.0, 0.92, 0.08, 1.0))
		mat_atk.set_shader_parameter("grosor_min", 2.0)
		mat_atk.set_shader_parameter("grosor_max", 3.5)
		mat_atk.set_shader_parameter("velocidad_pulso", 3.5)
		mat_atk.set_shader_parameter("intensidad_brillo", 1.35)
		sprite_enemigo.material = mat_atk


func _asegurar_indicadores_atk_phagos() -> void:
	if is_instance_valid(_aura_atk_phagos):
		_aura_atk_phagos.queue_free()
		_aura_atk_phagos = null
	if not is_instance_valid(_etiqueta_atk_phagos):
		var cont := Node2D.new()
		cont.name = "IndicadorAtkPhagos"
		cont.position = Vector2(0.0, -68.0)
		cont.z_index = 31
		var flecha := Polygon2D.new()
		flecha.polygon = PackedVector2Array([
			Vector2(-18.0, -8.0),
			Vector2(-8.0, -8.0),
			Vector2(-8.0, -1.0),
			Vector2(-3.0, -1.0),
			Vector2(-13.0, 10.0),
			Vector2(-23.0, -1.0),
			Vector2(-18.0, -1.0)
		])
		flecha.color = Color(1.0, 0.95, 0.12, 1.0)
		cont.add_child(flecha)
		var lbl := Label.new()
		lbl.text = "ATK"
		lbl.position = Vector2(-1.0, -10.0)
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.15, 1.0))
		lbl.add_theme_color_override("font_outline_color", Color(0.10, 0.08, 0.0, 1.0))
		lbl.add_theme_constant_override("outline_size", 4)
		cont.add_child(lbl)
		add_child(cont)
		_etiqueta_atk_phagos = cont


func _propagar_virulencia_en_cadena() -> void:
	if not is_inside_tree():
		return
	var radio_nube: float = 105.0
	var escena_raiz = _obtener_escena_actual()
	if escena_raiz != null:
		var script_nube = load("res://scripts/Efectos/NubeGasVirulencia.gd")
		if script_nube != null:
			var nube: Node2D = script_nube.new()
			nube.global_position = global_position
			if nube.has_method("configurar"):
				nube.configurar(radio_nube, 4.5, maxf(4.0, dano_veneno_por_segundo), 0.60)
			escena_raiz.add_child(nube)


func _activar_reduccion_cd_catalisis() -> void:
	if not is_inside_tree():
		return
	var arbol := get_tree()
	if arbol == null:
		return
	var reduccion_seg: float = 1.5
	var escena_raiz = _obtener_escena_actual()
	for h in arbol.get_nodes_in_group("heroes"):
		if h is Node2D and is_instance_valid(h) and not h.is_queued_for_deletion():
			if "vida_actual" in h and float(h.vida_actual) <= 0.0:
				continue
			var redujo: bool = false
			if "tiempo_recarga_actual" in h and float(h.tiempo_recarga_actual) > 0.0:
				h.tiempo_recarga_actual = maxf(0.0, float(h.tiempo_recarga_actual) - reduccion_seg)
				if float(h.tiempo_recarga_actual) <= 0.0 and "habilidad_lista" in h:
					h.habilidad_lista = true
				redujo = true
			if "cooldown_rafaga_restante" in h and float(h.cooldown_rafaga_restante) > 0.0:
				h.cooldown_rafaga_restante = maxf(0.0, float(h.cooldown_rafaga_restante) - reduccion_seg)
				redujo = true
			if "cooldown_provocacion_restante" in h and float(h.cooldown_provocacion_restante) > 0.0:
				h.cooldown_provocacion_restante = maxf(0.0, float(h.cooldown_provocacion_restante) - reduccion_seg)
				redujo = true
			if "cooldown_escudo_aliados_restante" in h and float(h.cooldown_escudo_aliados_restante) > 0.0:
				h.cooldown_escudo_aliados_restante = maxf(0.0, float(h.cooldown_escudo_aliados_restante) - reduccion_seg)
				redujo = true
			if redujo:
				if h.has_method("mostrar_indicador_cd_catalisis"):
					h.mostrar_indicador_cd_catalisis(1.6)


## Aplica la ralentización por onda ácida (Contraataque Enzimático de Phagos)
func aplicar_ralentizacion(factor: float = 0.70, duracion: float = 2.0) -> void:
	esta_ralentizado = true
	factor_ralentizacion = clampf(factor, 0.2, 0.95)
	temporizador_ralentizacion = duracion
	print("[Enemigo] %s ralentizado un %d%% durante %.1fs" % [name, int((1.0 - factor_ralentizacion) * 100), duracion])


## Inicializa el generador de burbujas verdes translúcidas que ascienden del cuerpo del enemigo
static var _textura_burbuja_veneno: Texture2D = null

static func _obtener_textura_burbuja_veneno() -> Texture2D:
	if _textura_burbuja_veneno != null:
		return _textura_burbuja_veneno
	var tam: int = 12
	var img := Image.create(tam, tam, false, Image.FORMAT_RGBA8)
	var centro := Vector2(5.5, 5.5)
	for y in range(tam):
		for x in range(tam):
			var d: float = Vector2(x, y).distance_to(centro)
			if d <= 5.2 and d >= 3.3:
				# Aro exterior de burbuja
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, 0.92))
			elif d < 3.3:
				# Interior translúcido + pequeño brillo superior izquierdo
				var es_brillo: bool = (x >= 3 and x <= 4 and y >= 3 and y <= 4)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, 0.95 if es_brillo else 0.35))
			else:
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, 0.0))
	_textura_burbuja_veneno = ImageTexture.create_from_image(img)
	return _textura_burbuja_veneno

func _inicializar_particulas_veneno() -> void:
	if particulas_veneno != null and is_instance_valid(particulas_veneno):
		return

	particulas_veneno = CPUParticles2D.new()
	particulas_veneno.name = "ParticulasVeneno"
	particulas_veneno.texture = _obtener_textura_burbuja_veneno()
	particulas_veneno.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	particulas_veneno.emitting = false
	particulas_veneno.one_shot = false
	particulas_veneno.amount = 16
	particulas_veneno.lifetime = 0.95
	particulas_veneno.explosiveness = 0.05
	particulas_veneno.z_index = 6

	# Origen en la base/centro del cuerpo del enemigo
	particulas_veneno.position = Vector2(0.0, -16.0)
	particulas_veneno.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particulas_veneno.emission_rect_extents = Vector2(18.0, 14.0)

	# Movimiento ascendente flotante (burbujas celulares)
	particulas_veneno.direction = Vector2(0.0, -1.0)
	particulas_veneno.spread = 26.0
	particulas_veneno.gravity = Vector2(0.0, -32.0)
	particulas_veneno.initial_velocity_min = 14.0
	particulas_veneno.initial_velocity_max = 28.0

	# Tamaño de burbujas claramente visibles
	particulas_veneno.scale_amount_min = 0.55
	particulas_veneno.scale_amount_max = 1.05

	# Color verde tóxico brillante con desvanecimiento alfa
	var grad = Gradient.new()
	grad.set_color(0, Color(0.35, 1.35, 0.35, 0.0))
	grad.add_point(0.2, Color(0.35, 1.35, 0.38, 0.90))
	grad.add_point(0.7, Color(0.22, 1.05, 0.30, 0.70))
	grad.set_color(1, Color(0.15, 0.85, 0.25, 0.0))
	particulas_veneno.color_ramp = grad

	add_child(particulas_veneno)


func _obtener_factor_tiempo_crono() -> float:
	var g_cr := get_node_or_null("/root/GestorGlobal")
	if g_cr != null and g_cr.get("crono_desatada_activa") == true:
		return 0.22
	return 1.0
