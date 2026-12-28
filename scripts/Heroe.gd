# ==============================================================================
# SCRIPT DEL HÉROE: Heroe.gd
# ==============================================================================
# Este script se encarga de controlar al personaje del jugador (héroe celular).
# Hereda de CharacterBody2D, que es la clase especializada de Godot 4 para entidades
# que se mueven mediante código y resuelven colisiones físicas con el entorno.
# ==============================================================================
extends CharacterBody2D

const SFX_CAMINAR_HEROES: AudioStreamWAV = preload("res://audio/Caminar heroes.wav")

# --- DEFINICIÓN DE SEÑALES ---
# Qué hace: Declara eventos a los que otros nodos pueden suscribirse (patrón observador).
# Para qué sirve: Notifica cuando el héroe realiza un ataque, recibe daño, muere o es pulsado en pantalla.
# Cómo funciona: Se emiten con la palabra clave emit_signal() o .emit() pasando argumentos.
signal ataque_ejecutado(dano: float, posicion_origen: Vector2)
signal heroe_tocado(heroe_instancia: CharacterBody2D)
signal dano_recibido(vida_restante: float, cantidad_dano: float)
signal heroe_muerto(heroe_instancia: CharacterBody2D)
signal habilidad_activada(nombre_habilidad: String, tiempo_recarga: float)
signal habilidad_disponible(nombre_habilidad: String)
signal segunda_habilidad_activada(nombre_habilidad: String, tiempo_recarga: float)
signal segunda_habilidad_disponible(nombre_habilidad: String)

# --- ESTADÍSTICAS BASE Y ATRIBUTOS CONFIGURABLES ---
# Qué hace: Define variables exportadas (@export) que aparecen en el inspector de Godot.
# Para qué sirve: Permite ajustar fácilmente los atributos de cada héroe sin modificar código.
# Cómo funciona: Se definen tipos de datos específicos (int, float, String) para garantizar
# seguridad de tipos y prevenir errores en tiempo de ejecución.

@export_group("Datos del Héroe")
## Identificador único del catálogo para este héroe (ej. "lyra", "macrofago", "dendritica").
@export var id_heroe: String = "lyra"

## Nombre identificador del héroe (ej. "Lyra", "Titán Fagocito").
@export var nombre_heroe: String = "Lyra"

## Rol o especialidad del héroe (ej. "Vigilante Linfocito", "Tanque Defensor").
@export var rol_heroe: String = "Vigilante Linfocito"

## Nivel actual del héroe (restringido de nivel 1 a 10 según diseño).
@export_range(1, 10) var nivel: int = 1

@export_group("Estadísticas de Combate")
## Puntos de vida máximos que puede tener el personaje.
@export var vida_maxima: float = 100.0

## Puntos de vida actuales del héroe.
var vida_actual: float = 100.0

## Poder ofensivo base utilizado al calcular el daño infligido a enemigos.
@export var poder_ataque: float = 18.0

## Defensa base que mitiga el daño recibido.
@export var defensa: float = 5.0

## Alcance efectivo para ataque en cuerpo a cuerpo (ej. daga celular).
@export var alcance_cuerpo_a_cuerpo: float = 40.0

## Alcance efectivo para ataque a distancia (ej. ballesta celular; 0.0 si solo es melé).
@export var alcance_distancia: float = 220.0

## Velocidad de desplazamiento en píxeles por segundo.
@export var velocidad_movimiento: float = 200.0

## Cadencia de ataque: tiempo en segundos que debe esperar entre cada ataque consecutivo.
@export var tiempo_entre_ataques: float = 1.0

# --- FASE 6: VARIABLES DE ARQUITECTURA BASE PARA HABILIDADES ACTIVAS ---
# Qué hace: Define los parámetros base y de enfriamiento (cooldown) para la habilidad activa del héroe.
# Para qué sirve: Administrar el tiempo de recarga, el estado de disponibilidad y las propiedades configurables de la habilidad.
# Cómo funciona: Se exportan variables configurables desde el Inspector de Godot 4 y se mantienen contadores internos
# que se descuentan en el bucle de procesamiento según el transcurso del tiempo del motor.

@export_group("Habilidad Activa")
## Nombre legible de la habilidad insignia del héroe (ej. "Disparo Táctico", "Escudo Fagocítico", "Aura Regenerativa").
@export var nombre_habilidad: String = "Habilidad Especial"

## Tiempo total de recarga (cooldown) en segundos necesario entre usos sucesivos de la habilidad.
@export var tiempo_recarga_habilidad: float = 8.0

## Tiempo restante actual de enfriamiento en segundos para que la habilidad vuelva a estar disponible.
var tiempo_recarga_actual: float = 0.0

## Estado booleano que indica si la habilidad está lista para ser activada por el jugador o la interfaz.
var habilidad_lista: bool = true

# --- FASE 6 - TAREA 2: VARIABLES ESPECÍFICAS DE HABILIDADES INSIGNIA ---
# Qué hace: Define parámetros y estados temporales para las habilidades de Lyra, Phagos y Aura.
# Para qué sirve: Almacenar estadísticas de combate, potenciaciones temporales y pasivas.
# Cómo funciona: Se usan variables de estado y contadores de tiempo descontados en el ciclo de física.

# --- MECÁNICAS ESPECÍFICAS DE LYRA: COMBATE HÍBRIDO Y PASIVAS ---
enum ModoCombate {
	REPOSO,
	DISTANCIA_BALLESTA,
	CUERPO_DAGA
}

## Modo de combate activo de Lyra (determinado dinámicamente por la distancia al enemigo).
var modo_combate_actual: ModoCombate = ModoCombate.REPOSO

## Contador de ataques consecutivos a distancia (cada 3er disparo aplica retroceso y aturdimiento).
var contador_ataques_distancia: int = 0

## Contador de ataques consecutivos cuerpo a cuerpo (cada 3er golpe aplica veneno continuo).
var contador_ataques_melee: int = 0

@export_group("Habilidad Lyra - Desatada")
## Daño perforante para el disparo táctico (habilidad legacy).
@export var dano_proyectil_lyra: float = 40.0

## Duración en segundos que permanece activo el estado Desatada.
@export var duracion_desatada: float = 6.0

## Multiplicador de daño ofensivo mientras Desatada está activa (+50% por defecto).
@export var multiplicador_dano_desatada: float = 1.5

## Multiplicador de cadencia (reduce el tiempo entre ataques para atacar más rápido, 0.6x = ~66% más veloz).
@export var multiplicador_cadencia_desatada: float = 0.6

## Multiplicador de velocidad de movimiento durante Desatada (+40% por defecto).
@export var multiplicador_velocidad_desatada: float = 1.4

## Bandera de estado que indica si Lyra está en frenesí celular (Desatada).
var desatada_activa: bool = false

## Temporizador regresivo para la duración de Desatada.
var temporizador_desatada: float = 0.0

# Copias de respaldo de atributos base de Lyra para restaurar fielmente al expirar Desatada:
var poder_ataque_base: float = 18.0
var tiempo_ataques_base: float = 1.0
var velocidad_movimiento_base: float = 200.0

@export_group("Pasiva Lyra - Supervivencia Celular")
## Tiempo de recarga en segundos para que la pasiva de supervivencia vuelva a estar disponible tras activarse.
@export var tiempo_recarga_supervivencia: float = 60.0

## Duración en segundos de la inmunidad absoluta al daño otorgada por el escudo de supervivencia.
@export var duracion_inmunidad_supervivencia: float = 3.0

## Indica si la pasiva salvavidas está cargada y lista para salvar a Lyra de un golpe letal.
var pasiva_supervivencia_disponible: bool = true

## Bandera de inmunidad total al daño activo durante la ventana de protección de supervivencia.
var es_inmune_al_dano: bool = false

## Temporizador para la duración de la inmunidad protectora.
var temporizador_inmunidad: float = 0.0

## Temporizador regresivo para recargar la pasiva de supervivencia.
var temporizador_recarga_supervivencia: float = 0.0

@export_group("Habilidad Phagos - Escudo de Absorción")
## Duración en segundos que permanece activo el escudo de absorción de daño (5.0 s para balance táctico).
@export var duracion_escudo_phagos: float = 5.0

## Porcentaje o factor de reducción de daño (ej. 0.60 reduce un 60% del daño recibido).
@export_range(0.0, 1.0) var porcentaje_reduccion_escudo: float = 0.60

## Bandera que indica si el escudo de absorción de Phagos está actualmente activo.
var escudo_activo: bool = false

# --- SISTEMA DE RALENTIZACIÓN / MODIFICADORES DE VELOCIDAD ---
var esta_ralentizado: bool = false
var temporizador_ralentizacion: float = 0.0
var factor_ralentizacion: float = 1.0

## Temporizador que cuenta el tiempo restante del escudo activo antes de disiparse.
var temporizador_escudo: float = 0.0

@export_group("Habilidad Aura - Regeneración Celular")
## Duración en segundos que perdura el área curativa en el escenario.
@export var duracion_area_aura: float = 6.0

## Radio circular en píxeles del área regenerativa de Aura.
@export var radio_area_aura: float = 110.0

## Cantidad de salud restaurada a cada aliado por pulso de curación.
@export var curacion_por_pulso_aura: float = 8.0

# --- CONTROL DEL TEMPORIZADOR DE ATAQUE Y ESTRICTA INMOVILIDAD ---
# Qué hace: Mide el tiempo restante antes de que el héroe pueda volver a atacar.
# Para qué sirve: Implementa el enfriamiento (cooldown) y asegura la regla táctica de combate:
# "Nadie ataca mientras camina. Solo se descuenta el temporizador con velocidad cero y en destino".
# Cómo funciona: Es un número flotante que se descuenta con delta en cada frame, pero ÚNICAMENTE
# cuando se cumplen simultáneamente las condiciones de inmovilidad y llegada.
var temporizador_ataque: float = 0.0

# Bandera que indica si el héroe está listo para realizar una acción ofensiva.
var listo_para_atacar: bool = false

# --- OBJETIVO ENEMIGO EN COMBATE ---
# Qué hace: Guarda la referencia al nodo enemigo actualmente fijado como blanco.
# Para qué sirve: Saber hacia quién disparar o golpear cuando el héroe está quieto y en rango.
# Cómo funciona: Se actualiza buscando periódicamente el enemigo vivo más cercano dentro del alcance,
# o priorizando el objetivo fijado manualmente por el jugador si está dentro de su alcance.
var enemigo_objetivo: Node2D = null

# Temporizador para la búsqueda periódica de enemigos en rango.
var temporizador_escaneo_enemigos: float = 0.0
const INTERVALO_ESCANEO_ENEMIGOS: float = 0.2

# --- VARIABLES DE SELECCIÓN Y CONTROL DE ESTADO ---
# Qué hace: Define si este héroe específico es el seleccionado activamente por el jugador.
# Para qué sirve: Permite que solo el héroe enfocado responda a órdenes de desplazamiento.
# Cómo funciona: Variable booleana que se activa mediante seleccionar() o deseleccionar().
var esta_seleccionado: bool = false

# --- VARIABLES DE NAVEGACIÓN Y CONTROL DE MOVIMIENTO ---
# Qué hace: Guarda la posición de destino a la que el héroe debe desplazarse tras un clic.
# Para qué sirve: Permite el movimiento táctico hacia un punto específico en el mapa.
# Cómo funciona: Vector2 almacena coordenadas bidimensionales (x, y) en el plano 2D.
var posicion_objetivo: Vector2 = Vector2.ZERO

# Bandera booleana que indica si el personaje está actualmente desplazándose hacia un destino.
var esta_moviendose: bool = false

# Bandera para cinemática de victoria y desactivación total de acciones
var modo_marcha_victoria: bool = false
var acciones_desactivadas: bool = false

# --- SISTEMA DE INMOVILIZACIÓN / ATRAPAMIENTO (MINA DE ESPÍCULO) ---
var esta_inmovilizado: bool = false
var temporizador_inmovilizacion: float = 0.0
var temporizador_aturdimiento_elite: float = 0.0
var efecto_visual_trampa: Node2D = null
## Inmunidad temporal post-inmovilización contra nuevas trampas/minas
var temporizador_inmunidad_inmovilizacion: float = 0.0
const DURACION_INMUNIDAD_TRAMPAS: float = 4.0

# --- VARIABLES DE TARJETAS MAYORES DE MUNDO 2 Y MUNDO 3 ---
# 1. Enlace de Escudo Compartido (Phagos - Mundo 2)
var temporizador_enlace_escudo: float = 0.0
var porcentaje_mitigacion_enlace: float = 0.35

# 2. Sobrecarga de Respuesta Inmune (Lyra - Mundo 2)
var temporizador_sobrecarga_inmune: float = 0.0
var sobrecarga_inmune_activa: bool = false
var _bono_dano_sobrecarga: float = 0.0
var _bono_cadencia_sobrecarga: float = 0.0

# 3. Resonancia en Cadena (Aura - Mundo 3)
var temporizador_inmunidad_cadena: float = 0.0

# 4. Sobrecarga Final (Lyra - Mundo 3)
var sobrecarga_final_activa: bool = false
var bono_probabilidad_critico: float = 0.0
var multiplicador_critico: float = 1.75
var _bono_vel_sobrecarga_final: float = 0.0
var _bono_vel_sobrecarga_pct: float = 0.0
var _bono_crit_sobrecarga: float = 0.0
var _sprite_contorno_sobrecarga: CanvasItem = null
var _material_previo_sobrecarga: Material = null
var _material_contorno_sobrecarga: ShaderMaterial = null

# Margen de distancia en píxeles para considerar que el personaje llegó a su objetivo.
# Esto evita temblores o vibraciones cuando el personaje está a fracciones de píxel del punto.
const UMBRAL_LLEGADA: float = 4.0

# Temporizador de seguridad para evitar que el héroe quede caminando infinitamente contra una pared
var _tiempo_sin_avance: float = 0.0
var _ultima_posicion_avance: Vector2 = Vector2.ZERO
var _ultima_dist_objetivo: float = 0.0
var _destinos_movimiento_pendientes: Array[Vector2] = []

# --- REFERENCIAS A NODOS HIJOS (EN ESPAÑOL) ---
# Qué hace: Obtiene accesos directos a los nodos secundarios de la escena usando get_node_or_null().
# Para qué sirve: Evita fallos si una escena especializada (como la modular de Lyra) estructura algunos nodos de forma personalizada.
# Cómo funciona: @onready inicializa las referencias al entrar al árbol. Si no existen, se mantienen como null sin arrojar excepciones.
@onready var colision_circular: CollisionShape2D = get_node_or_null("ColisionCircular")
@onready var sprite_personaje: Sprite2D = get_node_or_null("SpritePersonaje")
@onready var pivote_arma: Node2D = get_node_or_null("PivoteArma")
@onready var barra_vida: ProgressBar = get_node_or_null("BarraVida")
var _barra_fantasma: ProgressBar = null
var _tween_barra_fantasma: Tween = null
var _vida_anterior_barra: float = -1.0
var _estilo_fill_vida: StyleBoxFlat = null
var _tween_pulso_vida_baja: Tween = null
var _pulso_vida_baja_activo: bool = false
var _armadura_barra_visual: ColorRect = null
var _estado_blindado_barra: bool = false
var _timer_trazo_crono: float = 0.0
var _timer_afterimage_crono: float = 0.0
@onready var etiqueta_texto: Label = get_node_or_null("EtiquetaTexto")
@onready var circulo_seleccion: Line2D = get_node_or_null("CirculoSeleccion")
@onready var escudo_visual: Line2D = get_node_or_null("EscudoVisual")
var sombra_suelo: Sprite2D = null
var _tween_destello_barra_vida: Tween = null

# --- PASIVA DE AURA: RESONANCIA VITAL (ESCUDO DE EMERGENCIA Y VELOCIDAD) ---
var temporizador_escudo_emergencia: float = 0.0
var temporizador_buff_velocidad: float = 0.0
var tiene_escudo_emergencia: bool = false
var bono_velocidad_resonancia: float = 0.0
## Configuración visual del escudo de supervivencia de Lyra:
## "pixel_art": nuevo escudo animado en Aseprite (spritesheet con rayos y profundidad pixel art)
## "shader": escudo original por shader procedural (escudo_supervivencia.gdshader)
@export_enum("pixel_art", "shader") var modo_escudo_supervivencia: String = "pixel_art"
var material_escudo_supervivencia_lyra: ShaderMaterial = null
var nodo_escudo_supervivencia_lyra: ColorRect = null
var nodo_escudo_pixel_lyra: AnimatedSprite2D = null
var reproductor_sonido_caminata: AudioStreamPlayer2D = null
var _tween_sonido_caminata: Tween = null
var _posicion_caminata_anterior: Vector2 = Vector2.ZERO
@onready var brazo_organico: Node2D = get_node_or_null("PivoteArma/BrazoOrganico")
@onready var mano_ballesta: Node2D = get_node_or_null("PivoteArma/BrazoOrganico/ManoBallesta")
@onready var mano_daga: Node2D = get_node_or_null("PivoteArma/BrazoOrganico/ManoDaga")

# --- FASE 5: INTEGRACIÓN DEL NODO AGENTE DE NAVEGACIÓN 2D ---
@onready var agente_navegacion: NavigationAgent2D = get_node_or_null("AgenteNavegacion")


# ==============================================================================
# CICLO DE VIDA: _ready()
# ==============================================================================
# Qué hace: Se ejecuta una única vez cuando el nodo y sus hijos están listos en la escena.
# Para qué sirve: Inicializa estados, ajusta la interfaz de vida y textos con los datos base,
#                 configura las capas de colisión, se une al grupo "heroes" y habilita Y-Sort.
# Cómo funciona:
# 1. Configura la física en Godot 4:
#    - collision_layer = 2 (Capa 2: Héroes).
#    - collision_mask = 1 (Capa 1: Obstáculos). Los héroes no chocan entre sí ni con enemigos.
# 2. Se inscribe en el grupo "heroes" de Godot para facilitar la detección por enemigos.
# 3. Configura Y-Sort para profundidad isométrica.
# 4. Inicializa vida y actualiza elementos visuales.
# 5. Configura el nodo AgenteNavegacion sincronizándolo con la posición inicial.
func _ready() -> void:
	# --- CONFIGURACIÓN SELECTIVA DE COLISIONES FÍSICAS (CAPAS Y MÁSCARAS) ---
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1

	# Unimos al héroe al grupo global "heroes" para permitir consultas eficientes.
	add_to_group("heroes")
	_inicializar_sonido_caminata()

	# --- SISTEMA DE PROFUNDIDAD VISUAL Y-SORT (ESTILO KINGDOM RUSH) ---
	y_sort_enabled = true
	z_index = 0

	# Aplicar escalado por nivel y puntos de habilidad desde GestorGlobal:
	aplicar_progresion_de_nivel()

	# FASE 10: Aplicación de bonificaciones de equipamiento desde GlobalInventory:
	aplicar_bonificaciones_equipamiento()

	# Restaurar cargas permanentes acumuladas de Sobrecarga Inmune (Lyra - Mundo 2) al entrar a escena
	var gestor_sobrecarga = get_node_or_null("/root/GestorGlobal")
	if gestor_sobrecarga != null and "sobrecarga_inmune_acumulada_cargas" in gestor_sobrecarga and gestor_sobrecarga.sobrecarga_inmune_acumulada_cargas > 0:
		var cargas: int = gestor_sobrecarga.sobrecarga_inmune_acumulada_cargas
		aplicar_sobrecarga_inmune(
			float(cargas) * gestor_sobrecarga.BONO_DANO_SOBRECARGA_INMUNE,
			float(cargas) * gestor_sobrecarga.BONO_VEL_ATAQUE_SOBRECARGA_INMUNE,
			false
		)

	# Inicializamos la vida actual al valor máximo definido.
	vida_actual = vida_maxima
	
	# Establecemos que el punto objetivo inicial sea exactamente donde spawnea el héroe.
	posicion_objetivo = global_position
	
	# El héroe inicia preparado con su temporizador en cero (listo para atacar una vez quieto).
	temporizador_ataque = 0.0
	listo_para_atacar = true

	# Almacenamos los valores base de combate para el multiplicador de la habilidad Desatada:
	poder_ataque_base = poder_ataque
	tiempo_ataques_base = tiempo_entre_ataques
	velocidad_movimiento_base = velocidad_movimiento
	
	# Actualizamos la interfaz gráfica flotante (Barra de vida y Nombre).
	actualizar_interfaz_visual()
	
	# Instanciamos o configuramos la sombra elíptica a ras de suelo bajo los pies del héroe
	_inicializar_sombra_suelo()

	# Inicializamos o configuramos el círculo de selección elíptico en perspectiva isométrica
	_inicializar_circulo_seleccion()

	# Inicializamos el escudo visual protector ovalado con transparencia sólida
	_inicializar_escudo_visual()

	# Sincronizamos la visibilidad del círculo de selección según el estado inicial.
	establecer_seleccionado(esta_seleccionado)

	# Si es Lyra, preconfiguramos su brazo orgánico en reposo con armas guardadas:
	if es_lyra():
		cambiar_modo_combate(ModoCombate.REPOSO)

	# Conectar al evento global de subida de nivel para reproducir efecto visual
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_signal("heroe_subio_nivel"):
		gestor.heroe_subio_nivel.connect(_al_heroe_subio_nivel_global)

	# --- ESPERA DE SINCRONIZACIÓN CON EL SERVIDOR DE NAVEGACIÓN ---
	await get_tree().physics_frame

	# Una vez sincronizado el servidor, asignamos la posición inicial en el agente:
	if agente_navegacion != null:
		agente_navegacion.target_position = global_position


## Inicializa la sombra elíptica a ras de suelo debajo de los pies del personaje
func _inicializar_sombra_suelo() -> void:
	if sombra_suelo != null and is_instance_valid(sombra_suelo):
		return

	sombra_suelo = Sprite2D.new()
	sombra_suelo.name = "SombraSuelo"
	sombra_suelo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Importante: Mantener z_index = 0 con show_behind_parent = true.
	# Si se usa z_index = -1 relativo, en Godot la sombra se renderiza por debajo
	# del fondo del mapa (FondoArteria z_index=0), volviéndose invisible.
	# Con show_behind_parent = true se dibuja siempre sobre el fondo pero bajo los pies del héroe.
	sombra_suelo.z_index = 0
	sombra_suelo.show_behind_parent = true
	# Posición exactamente a ras de la base de los pies
	sombra_suelo.position = Vector2(0.0, 1.0)

	var ruta_textura: String = "res://sprites/Efectos/sombra_suelo_32x16.png"
	if ResourceLoader.exists(ruta_textura):
		sombra_suelo.texture = load(ruta_textura)
	else:
		sombra_suelo.texture = load("res://Assets/Efectos/sombra_suelo_32x16.png")

	# Tamaño adaptado a la escala aumentada 1.5x de los héroes (con mayor cobertura para notoriedad)
	if es_lyra() or id_heroe == "lyra":
		sombra_suelo.scale = Vector2(1.35, 1.15)
	elif id_heroe == "macrofago" or id_heroe == "phagos":
		# Phagos es el tanque de mayor volumen y peso
		sombra_suelo.scale = Vector2(1.7, 1.45)
	else:
		sombra_suelo.scale = Vector2(1.3, 1.15)

	# Tinte oscuro y nítido para máximo contraste sobre el lecho vascular
	sombra_suelo.modulate = Color(0.02, 0.0, 0.04, 0.92)
	add_child(sombra_suelo)
	move_child(sombra_suelo, 0)


## Inicializa y configura el círculo de selección con inclinación isométrica (elipse 2.5D)
func _inicializar_circulo_seleccion() -> void:
	if circulo_seleccion == null:
		# Si la escena no tenía un nodo CirculoSeleccion (ej. Aura o Phagos), lo creamos dinámicamente
		circulo_seleccion = Line2D.new()
		circulo_seleccion.name = "CirculoSeleccion"
		circulo_seleccion.z_index = 0
		circulo_seleccion.show_behind_parent = true
		add_child(circulo_seleccion)
		move_child(circulo_seleccion, 1) # justo encima de la sombra

	circulo_seleccion.width = 2.4
	circulo_seleccion.default_color = Color(1.0, 0.9, 0.28, 0.95)
	circulo_seleccion.position = Vector2(0.0, 0.0)

	# Radio adaptado según la escala del héroe:
	var radio_x: float = 24.0
	if id_heroe == "macrofago" or id_heroe == "phagos":
		radio_x = 28.0
	elif id_heroe == "dendritica" or id_heroe == "aura":
		radio_x = 23.0

	var factor_inclinacion_y: float = 0.45 # Inclinación isométrica para darle profundidad 2.5D
	var radio_y: float = radio_x * factor_inclinacion_y

	# Generamos los vértices de la elipse inclinada
	var puntos_elipse: PackedVector2Array = PackedVector2Array()
	var segmentos: int = 24
	for i in range(segmentos + 1):
		var angulo: float = float(i) * (TAU / float(segmentos))
		puntos_elipse.append(Vector2(cos(angulo) * radio_x, sin(angulo) * radio_y))

	circulo_seleccion.points = puntos_elipse
	circulo_seleccion.visible = esta_seleccionado


## Inicializa el escudo visual de emergencia/habilidad como un círculo bioenergético envolvente, sólido pero translúcido, sin contorno
func _inicializar_escudo_visual() -> void:
	if escudo_visual == null:
		return

	# Radio circular ampliado con margen holgado para que los personajes se vean bien dentro de la burbuja
	var radio: float = 34.0
	var centro_y: float = -20.0

	if id_heroe == "macrofago" or id_heroe == "phagos":
		radio = 38.0
		centro_y = -22.0
	elif id_heroe == "dendritica" or id_heroe == "aura":
		radio = 34.0
		centro_y = -20.0

	escudo_visual.position = Vector2(0.0, centro_y)
	escudo_visual.z_index = 2 # Por encima de sprites para dar efecto envolvente 3D

	# Al no querer contorno visible, dejamos el ancho en 0 o transparente
	escudo_visual.width = 0.0
	escudo_visual.default_color = Color(0.0, 0.0, 0.0, 0.0)

	# Generamos los vértices del círculo completo
	var puntos_circulo: PackedVector2Array = PackedVector2Array()
	var segmentos: int = 36
	for i in range(segmentos + 1):
		var angulo: float = float(i) * (TAU / float(segmentos))
		puntos_circulo.append(Vector2(cos(angulo) * radio, sin(angulo) * radio))

	escudo_visual.points = puntos_circulo

	# Creamos o actualizamos el relleno sólido translúcido interior (Polygon2D)
	var relleno_escudo: Polygon2D = escudo_visual.get_node_or_null("RellenoEscudo") as Polygon2D
	if relleno_escudo == null:
		relleno_escudo = Polygon2D.new()
		relleno_escudo.name = "RellenoEscudo"
		escudo_visual.add_child(relleno_escudo)

	# El relleno es un círculo uniforme suavemente bioluminiscente y translúcido
	relleno_escudo.polygon = puntos_circulo
	relleno_escudo.color = Color(0.22, 0.72, 1.0, 0.32)

	# Si es Lyra, cargamos y preparamos el shader de supervivencia morado con rayos intermitentes
	if es_lyra():
		var ruta_shader = "res://shaders/escudo_supervivencia.gdshader"
		if ResourceLoader.exists(ruta_shader):
			material_escudo_supervivencia_lyra = ShaderMaterial.new()
			material_escudo_supervivencia_lyra.shader = load(ruta_shader)
			material_escudo_supervivencia_lyra.set_shader_parameter("color_centro", Color(0.85, 0.55, 1.0, 0.30))
			material_escudo_supervivencia_lyra.set_shader_parameter("color_borde", Color(0.50, 0.05, 0.90, 0.85))
			material_escudo_supervivencia_lyra.set_shader_parameter("color_rayos", Color(1.0, 0.75, 2.0, 1.0))
			material_escudo_supervivencia_lyra.set_shader_parameter("radio", 0.48)
			material_escudo_supervivencia_lyra.set_shader_parameter("grosor_borde", 0.14)

		# Creamos el nodo dedicado de escudo de supervivencia si no existe
		if nodo_escudo_supervivencia_lyra == null:
			var escudo_superv: ColorRect = get_node_or_null("EscudoSupervivenciaLyra") as ColorRect
			if escudo_superv == null:
				escudo_superv = ColorRect.new()
				escudo_superv.name = "EscudoSupervivenciaLyra"
				escudo_superv.mouse_filter = Control.MOUSE_FILTER_IGNORE
				escudo_superv.custom_minimum_size = Vector2(80.0, 80.0)
				escudo_superv.size = Vector2(80.0, 80.0)
				escudo_superv.position = Vector2(-40.0, -60.0) # Centrado respecto al torso de Lyra
				escudo_superv.z_index = 4 # Por encima de sprites y sombras
				escudo_superv.visible = false
				add_child(escudo_superv)
			nodo_escudo_supervivencia_lyra = escudo_superv
			if material_escudo_supervivencia_lyra != null:
				nodo_escudo_supervivencia_lyra.material = material_escudo_supervivencia_lyra

		# Creamos el nodo de escudo Pixel Art animado si no existe
		if nodo_escudo_pixel_lyra == null:
			var escudo_pix: AnimatedSprite2D = get_node_or_null("EscudoSupervivenciaPixelLyra") as AnimatedSprite2D
			if escudo_pix == null:
				escudo_pix = AnimatedSprite2D.new()
				escudo_pix.name = "EscudoSupervivenciaPixelLyra"
				escudo_pix.position = Vector2(0.0, -20.0) # Centrado sobre el torso de Lyra
				escudo_pix.z_index = 4
				escudo_pix.visible = false
				
				# Construir SpriteFrames a partir de los frames en sprites/Efectos/EscudoLyraPixel/
				var s_frames: SpriteFrames = SpriteFrames.new()
				if not s_frames.has_animation("default"):
					s_frames.add_animation("default")
				s_frames.set_animation_speed("default", 12.0)
				s_frames.set_animation_loop("default", true)
				for idx in range(8):
					var r_frame = "res://sprites/Efectos/EscudoLyraPixel/frame_%02d.png" % idx
					if ResourceLoader.exists(r_frame):
						var tex: Texture2D = load(r_frame)
						s_frames.add_frame("default", tex)
				escudo_pix.sprite_frames = s_frames
				add_child(escudo_pix)
			nodo_escudo_pixel_lyra = escudo_pix


# ==============================================================================
# DETECCIÓN DE TOQUE DIRECTO AL PERSONAJE: _input_event(viewport, event, shape_idx)
# ==============================================================================
func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	# Verificamos si se pulsó con clic izquierdo o toque táctil directamente sobre el cuerpo del héroe.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		heroe_tocado.emit(self)


# ==============================================================================
# BUCLE DE FÍSICA: _physics_process(delta)
# ==============================================================================
func _physics_process(delta: float) -> void:
	var aturdido_por_elite: bool = temporizador_aturdimiento_elite > 0.0
	if aturdido_por_elite:
		temporizador_aturdimiento_elite = maxf(0.0, temporizador_aturdimiento_elite - delta)
		velocity = Vector2.ZERO
		move_and_slide()
	else:
		# Paso 1: Procesar desplazamiento físico con move_and_slide().
		procesar_movimiento_fisico()
	
	# Paso 1.5: Procesar inmovilización e inmunidad a trampas
	if esta_inmovilizado:
		temporizador_inmovilizacion -= delta
		if temporizador_inmovilizacion <= 0.0:
			liberar_inmovilizacion()
	elif temporizador_inmunidad_inmovilizacion > 0.0:
		temporizador_inmunidad_inmovilizacion -= delta
	
	# Paso 2: Escanear enemigos periódicamente si está quieto.
	temporizador_escaneo_enemigos -= delta
	if temporizador_escaneo_enemigos <= 0.0:
		temporizador_escaneo_enemigos = INTERVALO_ESCANEO_ENEMIGOS
		actualizar_enemigo_en_rango()

	# Paso 3: Procesar la condición de inmovilidad estricta y combate.
	if not aturdido_por_elite:
		procesar_estado_combate(delta)

	# Paso 4: Procesar el enfriamiento de la habilidad activa del héroe.
	procesar_enfriamiento_habilidad(delta)

	# Paso 5: Procesar la duración del escudo temporal (habilidad de Phagos).
	procesar_duracion_escudo(delta)

	# Paso 6: Procesar duración y efectos del estado Desatada de Lyra.
	procesar_duracion_desatada(delta)

	# Paso 7: Procesar pasiva de supervivencia e inmunidad temporal de Lyra.
	procesar_pasiva_supervivencia(delta)

	# Paso 8: Procesar escudo de emergencia y buff de velocidad de Resonancia Vital (Aura)
	procesar_resonancia_vital_buffs(delta)

	# Paso 9: Procesar temporizador de ralentización
	if esta_ralentizado:
		temporizador_ralentizacion -= delta
		if temporizador_ralentizacion <= 0.0:
			esta_ralentizado = false
			factor_ralentizacion = 1.0

	# Paso 10: Procesar efectos pasivos de artefactos (Invisibilidad, regeneración continua, burbuja)
	procesar_efectos_pasivos_equipamiento(delta)

	# Paso 11: Procesar temporizadores de perks de tarjetas mayores de héroe
	if temporizador_enlace_escudo > 0.0:
		temporizador_enlace_escudo -= delta
	if temporizador_inmunidad_cadena > 0.0:
		temporizador_inmunidad_cadena -= delta
	if temporizador_sobrecarga_inmune > 0.0:
		temporizador_sobrecarga_inmune -= delta
		if temporizador_sobrecarga_inmune <= 0.0:
			_terminar_sobrecarga_inmune()

	if sobrecarga_final_activa and vida_actual <= 0.0:
		desactivar_sobrecarga_final()

	var blindado_actual: bool = inmunidad_santuario_activa and vida_actual > 0.0
	if blindado_actual != _estado_blindado_barra:
		_actualizar_barra_blindada()

	_procesar_fx_crono_heroe(delta)
	_actualizar_sonido_caminata()


func _inicializar_sonido_caminata() -> void:
	var stream_caminata := SFX_CAMINAR_HEROES.duplicate() as AudioStreamWAV
	if stream_caminata == null:
		push_error("[Heroe] No se pudo preparar el sonido de caminata.")
		return
	stream_caminata.loop_mode = AudioStreamWAV.LOOP_FORWARD
	reproductor_sonido_caminata = AudioStreamPlayer2D.new()
	reproductor_sonido_caminata.name = "ReproductorSonidoCaminata"
	reproductor_sonido_caminata.stream = stream_caminata
	reproductor_sonido_caminata.volume_db = 0.0
	reproductor_sonido_caminata.max_distance = 2400.0
	reproductor_sonido_caminata.attenuation = 0.0
	if AudioServer.get_bus_index("SFX") != -1:
		reproductor_sonido_caminata.bus = "SFX"
	add_child(reproductor_sonido_caminata)
	_posicion_caminata_anterior = global_position


func _actualizar_sonido_caminata() -> void:
	if reproductor_sonido_caminata == null:
		return
	var distancia_recorrida: float = global_position.distance_to(_posicion_caminata_anterior)
	_posicion_caminata_anterior = global_position
	var hay_movimiento_real: bool = (
		(modo_marcha_victoria or esta_moviendose)
		and not esta_inmovilizado
		and distancia_recorrida > 0.1
	)
	if hay_movimiento_real:
		if _tween_sonido_caminata != null and _tween_sonido_caminata.is_valid():
			_tween_sonido_caminata.kill()
		reproductor_sonido_caminata.volume_db = 0.0
		if not reproductor_sonido_caminata.playing:
			reproductor_sonido_caminata.play()
	elif reproductor_sonido_caminata.playing and (_tween_sonido_caminata == null or not _tween_sonido_caminata.is_valid()):
		_tween_sonido_caminata = create_tween()
		_tween_sonido_caminata.tween_property(reproductor_sonido_caminata, "volume_db", -40.0, 0.12)
		_tween_sonido_caminata.tween_callback(func():
			if is_instance_valid(reproductor_sonido_caminata):
				reproductor_sonido_caminata.stop()
				reproductor_sonido_caminata.volume_db = 0.0
		)


# ==============================================================================
# RUTINA DE MOVIMIENTO FÍSICO: procesar_movimiento_fisico()
# ==============================================================================
# Qué hace: Resuelve la dirección, traslación suave y parada del personaje.
# Para qué sirve: Mantiene el código ordenado y modular dentro de _physics_process.
# Cómo funciona:
# 1. Si no está marcado como moviéndose, fija velocity a cero y sale.
# 2. Si está moviéndose, mide la distancia restante al objetivo.
# 3. Al entrar al radio de llegada (<= UMBRAL_LLEGADA), apaga el movimiento y deja velocidad en cero.
# 4. Mientras viaje, calcula el vector director unitario hacia el objetivo y ejecuta move_and_slide().
# ==============================================================================
# RUTINA DE MOVIMIENTO FÍSICO CON NAVMESH: procesar_movimiento_fisico()
# ==============================================================================
# Qué hace:
# Calcula la velocidad y dirección del héroe consultando los waypoints del nodo 'AgenteNavegacion'
# y ejecuta el desplazamiento cinemático con move_and_slide().
#
# Para qué sirve en el contexto del juego:
# Cumple con la Tarea 3 de la Fase 5:
# 1. Permite que el héroe se desplace hacia las coordenadas del clic del jugador.
# 2. En lugar de avanzar en una línea recta ciega que chocaría contra los obstáculos,
#    sigue la ruta poligonal calculada por el NavigationServer2D sobre la malla de RegionNavegacion,
#    bordeando con curvas suaves el coágulo, el abismo y los bordes de la arteria.
# 3. Al alcanzar el destino (is_navigation_finished()), apaga el movimiento, cancela la velocidad
#    y garantiza la inmovilidad estricta para que el héroe pueda atacar.
#
# Cómo funciona e interactúa con AgenteNavegacion:
# 1. Validación de estado: Si 'esta_moviendose' es falso, velocity se fuerza a Vector2.ZERO.
# 2. Detección de llegada mediante el agente:
#    - agente_navegacion.is_navigation_finished(): Devuelve true cuando el agente ha alcanzado
#      el punto final dentro del margen target_desired_distance.
#    - global_position.distance_to(posicion_objetivo) <= agente_navegacion.target_desired_distance:
#      Condición de respaldo geométrico euclidiano para mayor robustez.
# 3. Obtención del siguiente punto de paso (waypoint):
#    - agente_navegacion.get_next_path_position(): Consulta al servidor de navegación el próximo
#      punto vectorial en el camino que evita los obstáculos estáticos.
# 4. Cálculo del vector director:
#    - global_position.direction_to(siguiente_punto_camino): Produce un vector normalizado unitario.
#    - Se multiplica por velocidad_movimiento para obtener velocity.
# 5. Orientación visual del sprite:
#    - Según el signo de direccion.x, invierte horizontalmente el SpritePersonaje (flip_h).
# 6. move_and_slide(): Resuelve la física cinemática en Godot 4.
func procesar_movimiento_fisico() -> void:
	# Si está inmovilizado por una mina de Espículo, no puede desplazarse
	if esta_inmovilizado:
		_destinos_movimiento_pendientes.clear()
		velocity = Vector2.ZERO
		esta_moviendose = false
		return

	# Si está en marcha cinemática de victoria, marcha continua hacia la derecha sin freno y a paso lento
	if modo_marcha_victoria:
		var vel_marcha_lenta: float = 65.0
		velocity = Vector2.RIGHT * vel_marcha_lenta
		orientar_personaje(false)
		reproducir_caminata()
		move_and_slide()
		return

	# Si no tenemos orden activa de movernos, garantizamos velocidad vectorial estrictamente en cero.
	if not esta_moviendose:
		velocity = Vector2.ZERO
		_tiempo_sin_avance = 0.0
		return

	# Si el agente de navegación está disponible, usamos la navegación inteligente por malla:
	var vel_objetivo_frame: float = 0.0
	if agente_navegacion != null:
		# Verificamos si el agente ha completado su recorrido hasta el destino o punto inalcanzable más cercano:
		var distancia_objetivo: float = global_position.distance_to(posicion_objetivo)
		if distancia_objetivo <= agente_navegacion.target_desired_distance:
			if _avanzar_a_siguiente_destino_pendiente():
				velocity = Vector2.ZERO
				return
			velocity = Vector2.ZERO
			esta_moviendose = false
			_tiempo_sin_avance = 0.0
		elif agente_navegacion.is_navigation_finished():
			_destinos_movimiento_pendientes.clear()
			velocity = Vector2.ZERO
			esta_moviendose = false
			_tiempo_sin_avance = 0.0
		else:
			# Obtenemos la posición global del próximo punto de paso (waypoint) de la ruta:
			var siguiente_punto_camino: Vector2 = agente_navegacion.get_next_path_position()
			var dist_al_waypoint: float = global_position.distance_to(siguiente_punto_camino)

			if dist_al_waypoint <= agente_navegacion.path_desired_distance and agente_navegacion.is_navigation_finished():
				_destinos_movimiento_pendientes.clear()
				velocity = Vector2.ZERO
				esta_moviendose = false
				_tiempo_sin_avance = 0.0
				return

			# Si el servidor de navegación aún no sincronizó o el waypoint coincide con la posición actual,
			# respaldamos con dirección directa hacia el destino para evitar parones en cero:
			var destino_paso: Vector2 = siguiente_punto_camino if dist_al_waypoint >= 2.0 else posicion_objetivo
			var direccion: Vector2 = global_position.direction_to(destino_paso)

			# Multiplicamos la dirección unitaria por la velocidad configurada (píxeles por segundo):
			var vel_final: float = velocidad_movimiento * (1.0 + bono_velocidad_resonancia + _bono_vel_sobrecarga_pct) * (factor_ralentizacion if esta_ralentizado else 1.0)
			vel_objetivo_frame = vel_final
			velocity = direccion * vel_final

			# Orientación visual del sprite según la marcha horizontal:
			if absf(direccion.x) > 0.08:
				orientar_personaje(direccion.x < 0.0)
	else:
		# Modo de respaldo directo (en caso de ausencia del nodo agente):
		var distancia_al_objetivo: float = global_position.distance_to(posicion_objetivo)
		if distancia_al_objetivo <= UMBRAL_LLEGADA:
			if _avanzar_a_siguiente_destino_pendiente():
				velocity = Vector2.ZERO
				return
			velocity = Vector2.ZERO
			esta_moviendose = false
			_tiempo_sin_avance = 0.0
		else:
			var direccion_directa: Vector2 = global_position.direction_to(posicion_objetivo)
			var vel_final: float = velocidad_movimiento * (1.0 + bono_velocidad_resonancia + _bono_vel_sobrecarga_pct) * (factor_ralentizacion if esta_ralentizado else 1.0)
			vel_objetivo_frame = vel_final
			velocity = direccion_directa * vel_final
			if absf(direccion_directa.x) > 0.08:
				orientar_personaje(direccion_directa.x < 0.0)

	# Aplica el movimiento cinemático resolviendo colisiones con paredes o coágulos:
	move_and_slide()

	# Si toca cualquier pared/borde del suelo cerca del destino clicado, detener de inmediato para que pase a reposo y ataque
	if esta_moviendose and get_slide_collision_count() > 0:
		var num_cols: int = get_slide_collision_count()
		var dist_meta_actual: float = global_position.distance_to(posicion_objetivo)
		var hacia_dest: Vector2 = global_position.direction_to(posicion_objetivo)
		var bloqueado_contra_borde: bool = false
		for i_col in range(num_cols):
			var col_b := get_slide_collision(i_col)
			if col_b != null and col_b.get_normal().dot(hacia_dest) < -0.20:
				bloqueado_contra_borde = true
				break

		if bloqueado_contra_borde and dist_meta_actual <= 64.0:
			_destinos_movimiento_pendientes.clear()
			velocity = Vector2.ZERO
			esta_moviendose = false
			_tiempo_sin_avance = 0.0
			posicion_objetivo = global_position
			reproducir_idle()
			return

		# Si un obstáculo circular (ej. pilar) frena de frente al héroe lejos del destino (una sola pared), rodear por la tangente
		var col_wall := get_slide_collision(0)
		if col_wall != null and num_cols == 1 and dist_meta_actual > 64.0:
			var normal_w: Vector2 = col_wall.get_normal()
			if hacia_dest.dot(normal_w) < -0.72:
				var tang_a: Vector2 = normal_w.orthogonal()
				var tang_b: Vector2 = -tang_a
				var elegido: Vector2 = tang_a if tang_a.dot(hacia_dest) >= tang_b.dot(hacia_dest) else tang_b
				var vel_rodeo: float = velocidad_movimiento * (1.0 + bono_velocidad_resonancia + _bono_vel_sobrecarga_pct) * (factor_ralentizacion if esta_ralentizado else 1.0)
				velocity = (elegido * 0.85 + normal_w * 0.15).normalized() * vel_rodeo
				move_and_slide()

	# --- DETECCIÓN INTELIGENTE DE ATASCO / PARED INFRANQUEABLE ---
	# Detecta tanto falta de avance físico como deslizamiento contra cualquier límite (arriba, abajo, lados o esquinas) sin acercarse a la meta.
	if esta_moviendose:
		var delta_fis: float = maxf(get_physics_process_delta_time(), 0.001)
		var delta_avance: float = global_position.distance_to(_ultima_posicion_avance)
		var dist_meta_nueva: float = global_position.distance_to(posicion_objetivo)
		var progreso_hacia_meta: float = _ultima_dist_objetivo - dist_meta_nueva
		_ultima_posicion_avance = global_position
		_ultima_dist_objetivo = dist_meta_nueva
		var umbral_min: float = maxf(0.15, vel_objetivo_frame * delta_fis * 0.25)
		var tocando_obstaculo: bool = is_on_wall() or get_slide_collision_count() > 0
		var atascado_en_pared: bool = tocando_obstaculo and progreso_hacia_meta < (vel_objetivo_frame * delta_fis * 0.12)

		if delta_avance < umbral_min or atascado_en_pared:
			_tiempo_sin_avance += delta_fis
			if _tiempo_sin_avance >= 0.25:
				print("[Heroe] ", name, " destino inalcanzable o bloqueado por colisión. Deteniendo marcha en borde libre.")
				_destinos_movimiento_pendientes.clear()
				velocity = Vector2.ZERO
				esta_moviendose = false
				_tiempo_sin_avance = 0.0
				posicion_objetivo = global_position
				reproducir_idle()
		else:
			_tiempo_sin_avance = 0.0


func _avanzar_a_siguiente_destino_pendiente() -> bool:
	if _destinos_movimiento_pendientes.is_empty():
		return false
	_iniciar_orden_movimiento(_destinos_movimiento_pendientes.pop_front())
	return true


# ==============================================================================
# ORIENTACIÓN VISUAL: orientar_personaje(mirar_izquierda)
# ==============================================================================
# Qué hace: Voltea horizontalmente el aspecto visual del personaje según el sentido de la marcha o combate.
# Para qué sirve: Ofrece coherencia visual para que el héroe mire hacia su destino o hacia el objetivo atacado.
# Cómo funciona: Ajusta la propiedad 'flip_h' del Sprite2D en la plantilla genérica, o se sobrescribe en clases hijas.
func orientar_personaje(mirar_izquierda: bool) -> void:
	if sprite_personaje != null:
		sprite_personaje.flip_h = mirar_izquierda


# ==============================================================================
# ESCANEO DE ENEMIGOS EN RANGO: actualizar_enemigo_en_rango()
# ==============================================================================
# Qué hace: Busca el enemigo vivo más cercano que se encuentre dentro del alcance de ataque del héroe.
# Para qué sirve: Fijar un blanco para ejecutar el combate periódico cuando el héroe está detenido.
# Cómo funciona:
# 1. Obtiene los nodos del grupo "enemigos".
# 2. Determina el rango de combate efectivo: alcance_distancia si es > 0, o alcance_cuerpo_a_cuerpo.
## Detecta si el héroe está situado sobre alguna de las islas flotantes
func esta_sobre_isla_flotante() -> String:
	# Aislamiento estricto: solo aplica en el escenario del Jefe Final (Nivel 14 con IslasFlotantes/JefeFinalNihil)
	var escena_actual = get_tree().current_scene if get_tree() != null else null
	if escena_actual == null or (escena_actual.get_node_or_null("IslasFlotantes") == null and escena_actual.get_node_or_null("JefeFinalNihil") == null):
		return ""
	# Islas izquierdas: X entre 430 y 620, Y < 750 (borde superior del suelo ensanchado)
	if global_position.x >= 430.0 and global_position.x <= 620.0 and global_position.y < 750.0:
		return "izquierda"
	# Islas derechas: X entre 1440 y 1680, Y < 750
	if global_position.x >= 1440.0 and global_position.x <= 1680.0 and global_position.y < 750.0:
		return "derecha"
	return ""

## Evalúa si el héroe tiene permitido atacar a un objetivo según las reglas de escenario
func _obtener_escena_actual() -> Node:
	if not is_inside_tree():
		return null
	var arbol: SceneTree = get_tree()
	return arbol.current_scene if arbol != null else null

func puede_atacar_a_enemigo(nodo: Node2D) -> bool:
	if nodo == null or not is_instance_valid(nodo) or nodo.is_queued_for_deletion():
		return false
	
	# Si es una extremidad colosal del Jefe Final Nihil
	if "es_extremidad_jefe" in nodo and nodo.es_extremidad_jefe:
		var nombre_ext = nodo.get("nombre_extremidad")
		
		# El cuerpo/ojo del jefe final NO puede ser atacado en Fase 1 ni durante la niebla/guardianes
		if nombre_ext == "Ojo":
			var jefe = nodo.get("jefe_padre")
			if jefe == null:
				var escena_jefe_nihil = _obtener_escena_actual()
				if escena_jefe_nihil != null:
					jefe = escena_jefe_nihil.get_node_or_null("JefeFinalNihil")
			if jefe != null:
				if "ojo_vulnerable" in jefe and not jefe.ojo_vulnerable:
					return false
				if "fase_actual" in jefe and int(jefe.fase_actual) != 2: # 2 = FASE_2_VORTICE_CERCANO
					return false
			elif not nodo.is_in_group("enemigos"):
				return false

		if nombre_ext in ["Tentaculo", "Garra"]:
			# Regla estricta: Los héroes solo pueden atacar los brazos cuando están sobre una isla,
			# y únicamente al brazo correspondiente más cercano:
			# - Isla izquierda -> solo Tentáculo
			# - Isla derecha -> solo Garra
			var lado_isla = esta_sobre_isla_flotante()
			if lado_isla == "izquierda" and nombre_ext == "Tentaculo":
				return true
			if lado_isla == "derecha" and nombre_ext == "Garra":
				return true
			return false
	
	return true

# 3. Recorre los enemigos y selecciona el más cercano que esté dentro de dicho rango.
func actualizar_enemigo_en_rango() -> void:
	# Determinamos el rango máximo de ataque del héroe (distancia o cuerpo a cuerpo).
	var lado_isla = esta_sobre_isla_flotante()
	var rango_efectivo: float = alcance_distancia if alcance_distancia > 0.0 else alcance_cuerpo_a_cuerpo
	if lado_isla != "":
		rango_efectivo = maxf(rango_efectivo, 450.0)

	# Verificamos si el héroe está totalmente inmóvil para permitir sacar armas:
	var esta_totalmente_inmovil: bool = (not esta_moviendose) and velocity.is_zero_approx()

	enemigo_objetivo = null
	var distancia_minima: float = rango_efectivo

	# 1. MECÁNICA DE OBJETIVO MARCADO POR EL JUGADOR:
	# Si el jugador marcó manualmente un objetivo y dicho objetivo está dentro del rango efectivo del héroe,
	# el héroe prioriza atacar a ese objetivo aunque existan otros enemigos más cercanos.
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and "objetivo_enemigo_marcado" in gestor:
		var marcado = gestor.objetivo_enemigo_marcado
		if marcado != null and is_instance_valid(marcado) and not marcado.is_queued_for_deletion():
			var sigue_vivo: bool = true
			if "vida_actual" in marcado:
				sigue_vivo = marcado.vida_actual > 0.0
			if sigue_vivo and puede_atacar_a_enemigo(marcado):
				var dist_marcado: float = marcado.obtener_distancia_a_punto(global_position) if marcado.has_method("obtener_distancia_a_punto") else global_position.distance_to(marcado.global_position)
				var puede_alcanzar_marcado: bool = false
				var es_jefe: bool = ("es_extremidad_jefe" in marcado and marcado.es_extremidad_jefe)
				if es_jefe:
					if lado_isla != "" and dist_marcado <= 450.0:
						puede_alcanzar_marcado = true
				if dist_marcado <= rango_efectivo or puede_alcanzar_marcado:
					enemigo_objetivo = marcado
					distancia_minima = dist_marcado

	# 2. Si no hay objetivo marcado o no está a rango, selecciona al enemigo vivo más cercano:
	if enemigo_objetivo == null:
		var enemigos: Array[Node] = get_tree().get_nodes_in_group("enemigos")
		for nodo in enemigos:
			if (nodo is Node2D) and is_instance_valid(nodo) and not nodo.is_queued_for_deletion():
				# Comprobamos que el enemigo esté vivo y que las reglas permitan atacarlo
				var vivo: bool = true
				if "vida_actual" in nodo:
					vivo = nodo.vida_actual > 0.0
				if vivo and nodo.has_method("recibir_dano") and puede_atacar_a_enemigo(nodo):
					var dist: float = nodo.obtener_distancia_a_punto(global_position) if nodo.has_method("obtener_distancia_a_punto") else global_position.distance_to(nodo.global_position)
					var en_rango_jefe: bool = false
					var es_jefe_nodo: bool = ("es_extremidad_jefe" in nodo and nodo.es_extremidad_jefe)
					if es_jefe_nodo:
						if lado_isla != "" and dist <= 450.0:
							en_rango_jefe = true
					if dist <= distancia_minima or en_rango_jefe:
						distancia_minima = dist
						enemigo_objetivo = nodo

	# Si es Lyra: solo saca armas si está totalmente detenida y encontró blanco vivo:
	if es_lyra():
		if not esta_totalmente_inmovil or enemigo_objetivo == null:
			cambiar_modo_combate(ModoCombate.REPOSO)
		elif distancia_minima <= alcance_cuerpo_a_cuerpo:
			cambiar_modo_combate(ModoCombate.CUERPO_DAGA)
		else:
			cambiar_modo_combate(ModoCombate.DISTANCIA_BALLESTA)


# ==============================================================================
# RUTINA DE COMBATE E INMOVILIDAD: procesar_estado_combate(delta)
# ==============================================================================
# Qué hace: Implementa la regla "Nadie ataca mientras camina" y dispara daño periódico.
# Para qué sirve: Garantiza que un héroe solo cargue o ejecute ataques si está completamente estático en destino.
# Cómo funciona:
# 1. Comprueba la condición estricta:
#    - `not esta_moviendose`: el héroe no está en ruta.
#    - `velocity == Vector2.ZERO`: no hay inercia ni empuje externo.
# 2. Si la condición se cumple:
#    - Si el temporizador de ataque es mayor a 0, descuenta delta.
#    - Cuando llega a cero (<= 0), activa `listo_para_atacar = true`.
#    - Si tiene un enemigo en rango y listo_para_atacar es true, ejecuta el ataque e inflige daño.
# 3. Si la condición NO se cumple (el héroe está caminando):
#    - `listo_para_atacar = false`, bloqueando cualquier acción ofensiva durante el movimiento.
func procesar_estado_combate(delta: float) -> void:
	if acciones_desactivadas or modo_marcha_victoria:
		listo_para_atacar = false
		return

	# Verificamos la regla de oro: velocidad estrictamente igual a cero y sin ruta activa.
	var esta_totalmente_inmovil: bool = (not esta_moviendose) or velocity.length_squared() < 4.0

	if esta_totalmente_inmovil:
		if temporizador_ataque > 0.0:
			temporizador_ataque -= delta
			if temporizador_ataque <= 0.0:
				temporizador_ataque = 0.0
				listo_para_atacar = true
		else:
			listo_para_atacar = true

		# TAREA 3: Si está quieto, listo para atacar y tiene un enemigo en rango, ataca de forma periódica.
		if listo_para_atacar and enemigo_objetivo != null and is_instance_valid(enemigo_objetivo):
			ejecutar_ataque_a_objetivo(enemigo_objetivo)
	else:
		# REGLA ESTRICTA DE MOVIMIENTO: Mientras camina, nadie ataca.
		listo_para_atacar = false


# ==============================================================================
# ACCIÓN OFENSIVA CON OBJETIVO: ejecutar_ataque_a_objetivo(objetivo)
# ==============================================================================
# Qué hace: Aplica daño periódico al enemigo seleccionado y gestiona el arma según distancia.
# Para qué sirve: Implementar el sistema de combate híbrido de Lyra:
#                 - Modo a distancia (Ballesta): dispara proyectiles orgánicos; cada 3er ataque aplica retroceso y aturdimiento.
#                 - Modo cuerpo a cuerpo (Daga): golpe cercano; cada 3er ataque aplica veneno temporal.
#                 - Si la habilidad "Desatada" está activa, TODOS los ataques (distancia y melee) aplican veneno.
# Cómo funciona:
# 1. Comprueba inmovilidad estricta y disponibilidad para atacar.
# 2. Mide la distancia euclidiana hacia el enemigo objetivo.
# 3. Si es Lyra, conmuta entre ballesta o daga según el umbral de alcance_cuerpo_a_cuerpo,
#    ejecuta la animación correspondiente y evalúa los contadores de 3er golpe (módulo % 3).
# 4. Si es otro héroe, inflige su daño base directo.
# 5. Reinicia el temporizador de cadencia.
func ejecutar_ataque_a_objetivo(objetivo: Node2D) -> bool:
	# Doble validación de seguridad de inmovilidad:
	if not listo_para_atacar or (esta_moviendose and velocity.length_squared() >= 4.0):
		return false

	if objetivo == null or not is_instance_valid(objetivo) or objetivo.is_queued_for_deletion():
		return false

	# Medimos la distancia vectorial hacia el enemigo objetivo (respetando extremidades colosales de jefe):
	var distancia: float = objetivo.obtener_distancia_a_punto(global_position) if objetivo.has_method("obtener_distancia_a_punto") else global_position.distance_to(objetivo.global_position)

	# Orientar el sprite hacia el enemigo:
	var dir_x: float = objetivo.global_position.x - global_position.x
	if dir_x != 0.0:
		orientar_personaje(dir_x < 0.0)

	# Orientar el pivote del arma hacia las coordenadas del objetivo:
	if pivote_arma != null:
		pivote_arma.look_at(objetivo.global_position)

	if es_lyra():
		# ======================================================================
		# SISTEMA DE COMBATE ESPECIALIZADO DE LYRA (ANTICUERPO T TRANSFORMABLE)
		# ======================================================================
		if distancia <= alcance_cuerpo_a_cuerpo:
			# --- MODO CUERPO A CUERPO (DAGA ORGÁNICA) ---
			if modo_combate_actual != ModoCombate.CUERPO_DAGA:
				cambiar_modo_combate(ModoCombate.CUERPO_DAGA)

			# Animación visual: estocada fluida con deformación celular:
			reproducir_animacion_ataque_daga()

			# Incrementamos el contador de ataques cuerpo a cuerpo de Lyra:
			contador_ataques_melee += 1
			# Comprobamos la condición del 3er ataque mediante la operación matemática módulo (%):
			var es_tercer_golpe_melee: bool = (contador_ataques_melee % 3 == 0)

			# Daño físico directo de impacto celular:
			if objetivo.has_method("recibir_dano"):
				objetivo.recibir_dano(poder_ataque)

			# FASE 10: Aplicación de Robo de Vida pasivo por equipamiento:
			aplicar_robo_de_vida(poder_ataque)

			# Pasiva: Cada 3er golpe envenena al enemigo. Si "Desatada" está activa, TODOS los ataques envenenan:
			if es_tercer_golpe_melee or desatada_activa:
				if objetivo.has_method("aplicar_veneno"):
					# Inflige 20 puntos de daño tóxico repartidos a lo largo de 3.5 segundos:
					objetivo.aplicar_veneno(20.0, 3.5)
				print("[Heroe] ¡Lyra asestó Daga Celular envenenada a ", objetivo.name, " (3er golpe: ", es_tercer_golpe_melee, ", Desatada: ", desatada_activa, ")!")
		else:
			# --- MODO A DISTANCIA (BALLESTA ORGÁNICA) ---
			if modo_combate_actual != ModoCombate.DISTANCIA_BALLESTA:
				cambiar_modo_combate(ModoCombate.DISTANCIA_BALLESTA)

			# Animación visual: retroceso elástico del arco bio-celular:
			reproducir_animacion_disparo_ballesta()

			# Incrementamos el contador de disparos a distancia:
			contador_ataques_distancia += 1
			# Comprobamos la condición del 3er ataque a distancia:
			var es_tercer_disparo: bool = (contador_ataques_distancia % 3 == 0)

			# Instanciamos y disparamos el proyectil orgánico:
			var escena_proyectil: PackedScene = load("res://escenas/ProyectilOrganico.tscn")
			if escena_proyectil != null:
				var instancia_saeta: Area2D = escena_proyectil.instantiate() as Area2D
				if instancia_saeta != null:
					# Añadimos la saeta al contenedor global de entidades para desacoplarla de Lyra:
					var contenedor_padre: Node = get_parent()
					if contenedor_padre != null:
						contenedor_padre.add_child(instancia_saeta)
					else:
						var escena_saeta = _obtener_escena_actual()
						if escena_saeta != null:
							escena_saeta.add_child(instancia_saeta)

					var punto_origen: Vector2 = pivote_arma.global_position if pivote_arma != null else (global_position + Vector2(0.0, -25.0))
					var centro_objetivo: Vector2 = objetivo.global_position + Vector2(0.0, -16.0)
					if objetivo.has_node("ColisionCircular"):
						centro_objetivo = objetivo.get_node("ColisionCircular").global_position
					var vector_direccion: Vector2 = punto_origen.direction_to(centro_objetivo)

					# Disparamos pasando si es el 3er golpe (knockback + stun), si lleva veneno (Desatada activa) y la referencia a self para robo de vida:
					if instancia_saeta.has_method("disparar"):
						instancia_saeta.disparar(punto_origen, vector_direccion, poder_ataque, es_tercer_disparo, desatada_activa, desatada_activa, self)
				print("[Heroe] ¡Lyra disparó Saeta Orgánica a ", objetivo.name, " (3er disparo: ", es_tercer_disparo, ", Desatada: ", desatada_activa, ")!")
	else:
		# Comportamiento general para otros héroes celulares:
		if objetivo.has_method("recibir_dano"):
			objetivo.recibir_dano(poder_ataque)

		# Aplicamos robo de vida en héroes estándar al asestar daño:
		aplicar_robo_de_vida(poder_ataque)

	# Emitimos la señal de ataque ejecutado para efectos de sonido o partículas:
	ataque_ejecutado.emit(poder_ataque, global_position)

	# Reiniciamos el tiempo de espera para el próximo ataque (enfriamiento):
	temporizador_ataque = tiempo_entre_ataques
	listo_para_atacar = false

	return true


# ==============================================================================
# RECEPCIÓN DE DAÑO: recibir_dano(cantidad)
# ==============================================================================
# Qué hace: Reduce la salud del héroe mitigada por su defensa, el escudo de Phagos o la pasiva de Lyra.
# Para qué sirve: Integrar la nueva Pasiva de Supervivencia de Lyra:
#                 - Si un golpe letal fuese a derrotarla, se activa un escudo protector que la deja
#                   con exactamente 1 punto de vida y la vuelve inmune al daño por un corto periodo de tiempo.
# Cómo funciona:
# 1. Comprueba si 'es_inmune_al_dano' es verdadero: si lo es, anula todo el daño recibido.
# 2. Aplica la mitigación del escudo biológico de Phagos si está activo.
# 3. Calcula 'dano_efectivo' restando la defensa base.
# 4. Si el daño dejaría a Lyra con vida <= 0 y su pasiva de supervivencia está disponible:
#    invoca 'activar_escudo_supervivencia()', dejando su vida en 1.0 e iniciando la ventana de inmunidad.
# 5. Si no aplica supervivencia, reduce vida_actual y si llega a 0, emite señal heroe_muerto y queue_free().
func recibir_dano(cantidad: float, fuente_dano = null) -> void:
	# Si el héroe está bajo inmunidad protectora (Pasiva, Domo o Santuario Inmune), ignora el daño:
	if es_inmune_al_dano or domo_anti_muerte_activo or inmunidad_santuario_activa:
		print("[Heroe] ¡", nombre_heroe, " es INMUNE al daño gracias a su escudo protector/domo!")
		return

	if fuente_dano != null and is_instance_valid(fuente_dano):
		ultimo_atacante = fuente_dano

	var dano_a_procesar: float = cantidad

	# Reducción de daño infligido por Corrosión Virulenta de Phagos:
	if fuente_dano != null and is_instance_valid(fuente_dano) and "esta_atk_reducido_phagos" in fuente_dano and bool(fuente_dano.esta_atk_reducido_phagos):
		var factor_atk: float = float(fuente_dano.factor_reduccion_atk_phagos) if "factor_reduccion_atk_phagos" in fuente_dano else 0.65
		dano_a_procesar *= factor_atk

	# FASE 6 - TAREA 2: Escudo de absorción temporal de Phagos o Escudo de Emergencia (Resonancia Vital de Aura):
	if escudo_activo or tiene_escudo_emergencia:
		var factor_residual: float = max(0.0, 1.0 - porcentaje_reduccion_escudo)
		dano_a_procesar *= factor_residual
		print("[Heroe] ¡Escudo de ", nombre_heroe, " absorbió daño! De ", cantidad, " a ", dano_a_procesar)

	# Calculamos el daño efectivo considerando la defensa del héroe (mínimo 1.0 de daño recibido):
	var dano_efectivo: float = max(1.0, dano_a_procesar - defensa)

	# FASE 10: Aplicación de Mitigación porcentual por equipamiento:
	if bono_mitigacion_equipamiento > 0.0:
		var factor_mitigacion: float = max(0.0, 1.0 - (bono_mitigacion_equipamiento / 100.0))
		dano_efectivo = max(1.0, dano_efectivo * factor_mitigacion)

	# Mitigación por Enlace de Escudo Compartido (Phagos Perk):
	if temporizador_enlace_escudo > 0.0:
		dano_efectivo = max(1.0, dano_efectivo * (1.0 - porcentaje_mitigacion_enlace))

	# Mitigación por Santuario Vital (Evolución Pasiva 1 de Aura):
	if temporizador_santuario_vital_aura > 0.0:
		dano_efectivo = max(1.0, dano_efectivo * 0.75)

	# Multiplicador silencioso de Supervivencia cuando el héroe permanece en el mismo punto:
	if has_meta("multiplicador_dano_quieto_sup"):
		var mult_quieto: float = maxf(1.0, float(get_meta("multiplicador_dano_quieto_sup", 1.0)))
		if mult_quieto > 1.0:
			dano_efectivo *= mult_quieto

	# Absorción por Escudo de Exceso de Curación de Santuario Vital (no acumulable):
	if escudo_santuario_vital_activo and puntos_escudo_santuario_vital > 0.0:
		if dano_efectivo <= puntos_escudo_santuario_vital:
			puntos_escudo_santuario_vital -= dano_efectivo
			dano_efectivo = 0.0
			return
		else:
			dano_efectivo -= puntos_escudo_santuario_vital
			desactivar_escudo_santuario_vital()

	# FASE 10: Reflejo de daño hacia el atacante si está configurado:
	if bono_reflejo_equipamiento > 0.0 and ultimo_atacante != null and is_instance_valid(ultimo_atacante) and not ultimo_atacante.is_queued_for_deletion():
		if ultimo_atacante.has_method("recibir_dano"):
			var dano_reflejado: float = dano_efectivo * (bono_reflejo_equipamiento / 100.0)
			ultimo_atacante.recibir_dano(dano_reflejado, self)
			print("[Heroe] ", nombre_heroe, " reflejó ", dano_reflejado, " de daño hacia ", ultimo_atacante.name)

	# Absorción de daño por Burbuja Salvavidas Esmeralda (Flor de Regeneración Primaria)
	if burbuja_salvavidas_activa and puntos_escudo_burbuja > 0.0:
		if dano_efectivo <= puntos_escudo_burbuja:
			puntos_escudo_burbuja -= dano_efectivo
			print("[Heroe] ¡Burbuja Esmeralda absorbió todo el impacto! Daño absorbido: %.1f | Escudo restante: %.1f" % [dano_efectivo, puntos_escudo_burbuja])
			dano_efectivo = 0.0
			return
		else:
			dano_efectivo -= puntos_escudo_burbuja
			print("[Heroe] ¡Burbuja Esmeralda colapsó absorbiendo %.1f de daño! Daño residual filtrado: %.1f" % [puntos_escudo_burbuja, dano_efectivo])
			desactivar_burbuja_salvavidas()

	# ==========================================================================
	# BASTIÓN FAGOCÍTICO ALFA: DOMO DE INVULNERABILIDAD ANTE GOLPE MORTAL (TANQUE)
	# ==========================================================================
	if bono_domo_anti_muerte > 0.0 and (vida_actual - dano_efectivo <= 0.0) and domo_anti_muerte_disponible:
		activar_domo_anti_muerte(bono_domo_anti_muerte)
		return

	# ==========================================================================
	# PASIVA 2 DE SUPERVIVENCIA DE LYRA: SALVAVIDAS ANTE GOLPE LETAL
	# ==========================================================================
	# Evaluamos si este golpe letal derrotaría a Lyra y si tiene la pasiva 2 desbloqueada:
	var tiene_pasiva_supervivencia_desbloqueada: bool = true
	if es_lyra() and has_method("_tiene_mejora"):
		tiene_pasiva_supervivencia_desbloqueada = call("_tiene_mejora", "pasiva_2")

	if es_lyra() and (vida_actual - dano_efectivo <= 0.0) and pasiva_supervivencia_disponible and tiene_pasiva_supervivencia_desbloqueada:
		activar_escudo_supervivencia()
		return

	vida_actual -= dano_efectivo

	# Coraza de Queratina Regenerativa (Reliquia de Phagos): pulso de daño igual a % DEF al recibir golpes
	if bono_regen_pulso_por_defensa > 0.0 and vida_actual > 0.0 and _cd_pulso_coraza_queratina <= 0.0:
		_emitir_pulso_coraza_queratina()

	# En el Nivel 2 ningún héroe puede bajar de 1 de vida
	var escena_nivel = _obtener_escena_actual()
	if escena_nivel != null and "numero_nivel_actual" in escena_nivel and escena_nivel.numero_nivel_actual == 2:
		if vida_actual < 1.0:
			vida_actual = 1.0

	# Emitimos la señal de daño recibido para retroalimentación visual o numérica en pantalla:
	dano_recibido.emit(vida_actual, dano_efectivo)

	# Refrescamos la barra de vida gráfica flotante:
	actualizar_interfaz_visual()

	# Retroalimentación visual: Iluminar la barra de vida en color rojizo claro al recibir daño
	iluminar_barra_vida_dano()

	# Condicional de derrota: si los puntos de vida llegan a cero o menos:
	if vida_actual <= 0.0:
		vida_actual = 0.0
		if GestorGlobal != null:
			if es_inmune_al_dano and GestorGlobal.has_method("detener_sfx_escudo_lyra"):
				GestorGlobal.detener_sfx_escudo_lyra(false)
			if "_tiempo_curacion_restante" in self and float(get("_tiempo_curacion_restante")) > 0.0 and GestorGlobal.has_method("detener_sfx_aura_curacion"):
				GestorGlobal.detener_sfx_aura_curacion(false)
			if has_method("_limpiar_arcos_enlace"):
				call("_limpiar_arcos_enlace", false)
		# Si el héroe derrotado es Aura o tenía escudos proyectados, asegurar limpieza
		if has_method("_cancelar_escudos_emergencia_en_aliados"):
			call("_cancelar_escudos_emergencia_en_aliados")
		remover_escudo_emergencia()
		heroe_muerto.emit(self)
		# queue_free() libera de forma segura el nodo de la memoria de Godot:
		queue_free()


## Ejecuta la muerte por caída al vacío al derrumbarse una plataforma/isla
## Lyra u otros héroes NO pueden activar su escudo salvavidas ante una caída al vacío.
func caer_al_vacio() -> void:
	if vida_actual <= 0.0 or is_queued_for_deletion():
		return
	
	print("[Heroe] ¡%s cae al abismo! Muerte definitiva sin escudo salvavidas." % name)
	vida_actual = 0.0
	actualizar_interfaz_visual()
	
	# Desactivamos control de movimiento y colisiones
	set_process(false)
	set_physics_process(false)
	collision_layer = 0
	collision_mask = 0
	esta_moviendose = false
	velocity = Vector2.ZERO
	
	# Desactivar escudos e inmunidades
	if GestorGlobal != null:
		if es_inmune_al_dano and GestorGlobal.has_method("detener_sfx_escudo_lyra"):
			GestorGlobal.detener_sfx_escudo_lyra(false)
		if "_tiempo_curacion_restante" in self and float(get("_tiempo_curacion_restante")) > 0.0 and GestorGlobal.has_method("detener_sfx_aura_curacion"):
			GestorGlobal.detener_sfx_aura_curacion(false)
		if has_method("_limpiar_arcos_enlace"):
			call("_limpiar_arcos_enlace", false)
	es_inmune_al_dano = false
	tiene_escudo_emergencia = false
	escudo_activo = false
	domo_anti_muerte_activo = false
	inmunidad_santuario_activa = false
	burbuja_salvavidas_activa = false
	if escudo_visual != null:
		escudo_visual.visible = false
	if nodo_escudo_pixel_lyra != null:
		nodo_escudo_pixel_lyra.visible = false
	if nodo_escudo_supervivencia_lyra != null:
		nodo_escudo_supervivencia_lyra.visible = false
	
	# Animación de caída hacia el abismo: encogimiento y descenso rápido
	var tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "position:y", position.y + 350.0, 1.2)
	tw.tween_property(self, "scale", scale * 0.1, 1.2)
	tw.tween_property(self, "modulate:a", 0.0, 1.2)
	tw.tween_property(self, "rotation_degrees", randf_range(-60.0, 60.0), 1.2)
	
	await tw.finished
	
	if has_method("_cancelar_escudos_emergencia_en_aliados"):
		call("_cancelar_escudos_emergencia_en_aliados")
	remover_escudo_emergencia()
	heroe_muerto.emit(self)
	queue_free()

## Aplica un efecto de ralentización temporal al héroe (usado por trampas o ataques de enemigos)
func aplicar_ralentizacion(factor: float = 0.5, duracion: float = 1.0) -> void:
	esta_ralentizado = true
	factor_ralentizacion = clampf(factor, 0.2, 0.95)
	temporizador_ralentizacion = max(temporizador_ralentizacion, duracion)
	print("[Heroe] %s ralentizado (factor: %.2f) por %.1fs" % [name, factor_ralentizacion, duracion])


## Aplica inmovilización total (usada por la Mina de Espículo)
func inmovilizar(duracion: float) -> void:
	if temporizador_inmunidad_cadena > 0.0 or temporizador_inmunidad_inmovilizacion > 0.0:
		print("[Heroe] %s es INMUNE a la inmovilización/trampa." % name)
		return
	esta_inmovilizado = true
	temporizador_inmovilizacion = max(temporizador_inmovilizacion, duracion)
	velocity = Vector2.ZERO
	esta_moviendose = false
	var escena_raiz = get_tree().current_scene if get_tree() != null else null
	if escena_raiz != null:
		var script_num = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
		if script_num != null and script_num.has_method("crear_texto"):
			script_num.crear_texto(escena_raiz, global_position + Vector2(0.0, -34.0), "¡ATRAPADO!", Color(1.0, 0.45, 0.25, 1.0), 11)
	print("[Heroe] ¡%s ha sido ATRAPADO e INMOVILIZADO por %.1fs!" % [name, duracion])


func aplicar_aturdimiento(duracion: float) -> void:
	if duracion <= 0.0 or vida_actual <= 0.0:
		return
	if temporizador_inmunidad_cadena > 0.0 or temporizador_inmunidad_inmovilizacion > 0.0:
		return
	temporizador_aturdimiento_elite = maxf(temporizador_aturdimiento_elite, duracion)
	velocity = Vector2.ZERO
	esta_moviendose = false
	if "atacando" in self:
		set("atacando", false)
	listo_para_atacar = false


## Libera al héroe del estado de inmovilización y le otorga unos segundos de inmunidad a trampas
func liberar_inmovilizacion() -> void:
	esta_inmovilizado = false
	temporizador_inmovilizacion = 0.0
	temporizador_inmunidad_inmovilizacion = DURACION_INMUNIDAD_TRAMPAS
	print("[Heroe] %s se ha liberado de la inmovilización. Inmunidad temporal a trampas activa por %.1fs." % [name, DURACION_INMUNIDAD_TRAMPAS])


## Otorga inmunidad total contra inmovilización y trampas (Resonancia en Cadena de Aura)
func otorgar_inmunidad_inmovilizacion(duracion: float = 6.0) -> void:
	liberar_inmovilizacion()
	temporizador_inmunidad_cadena = max(temporizador_inmunidad_cadena, duracion)
	temporizador_inmunidad_inmovilizacion = max(temporizador_inmunidad_inmovilizacion, duracion)
	temporizador_ralentizacion = 0.0
	factor_ralentizacion = 1.0
	esta_ralentizado = false
	print("[Heroe] %s ha recibido INMUNIDAD TOTAL a inmovilizaciones por %.1fs." % [name, duracion])


## Consulta si el héroe es actualmente inmune a quedar inmovilizado por trampas
func es_inmune_a_trampas() -> bool:
	return esta_inmovilizado or temporizador_inmunidad_inmovilizacion > 0.0 or temporizador_inmunidad_cadena > 0.0


# ==============================================================================
# RESTAURACIÓN DE SALUD: curar_vida(cantidad)
# ==============================================================================
# Qué hace:
# Aumenta los puntos de salud actuales del héroe sin sobrepasar la vida máxima.
#
# Para qué sirve en el contexto del juego:
# Permite que habilidades de soporte como el "Aura Regenerativa" o artefactos celulares
# curen a los miembros del escuadrón durante o después del combate.
#
# Cómo funciona:
# 1. Comprueba si el héroe está vivo ('vida_actual > 0.0').
# 2. Suma 'cantidad' a 'vida_actual'.
# 3. Utiliza la función 'min(vida_actual, vida_maxima)' para no exceder el tope de vida.
# 4. Refresca la barra de salud visual invocando 'actualizar_interfaz_visual()'.
func curar_vida(cantidad: float) -> void:
	# Si el héroe ya ha sido destruido o no tiene vida, no puede regenerar:
	if vida_actual <= 0.0:
		return

	if has_meta("mult_curacion_sup"):
		cantidad *= float(get_meta("mult_curacion_sup"))

	# Incrementamos la vida acotando al límite máximo:
	vida_actual = min(vida_actual + cantidad, vida_maxima)

	# Refrescamos la barra de vida en pantalla:
	actualizar_interfaz_visual()

	# Emitimos número verde flotante de curación sobre el personaje
	var escena_raiz = _obtener_escena_actual()
	if escena_raiz != null:
		var script_num = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
		if script_num != null and script_num.has_method("crear_numero"):
			var contenedor = escena_raiz.get_node_or_null("Entidades")
			if contenedor == null:
				contenedor = escena_raiz
			script_num.crear_numero(contenedor, global_position + Vector2(0.0, -22.0), cantidad, Color(0.3, 1.4, 0.45, 1.0))


func remover_escudo_emergencia() -> void:
	tiene_escudo_emergencia = false
	temporizador_escudo_emergencia = 0.0
	bono_velocidad_resonancia = 0.0
	temporizador_buff_velocidad = 0.0
	if not escudo_activo and escudo_visual != null and not es_inmune_al_dano:
		escudo_visual.visible = false
		escudo_visual.scale = Vector2.ONE
		escudo_visual.modulate.a = 1.0
		var relleno: Polygon2D = escudo_visual.get_node_or_null("RellenoEscudo") as Polygon2D
		if relleno != null:
			relleno.material = null
			relleno.color = Color(0.22, 0.72, 1.0, 0.32)


# --- EVOLUCIÓN PASIVA 1 DE AURA: SANTUARIO VITAL ---
var temporizador_santuario_vital_aura: float = 0.0
var _sprite_aura_verde_santuario: CanvasItem = null
var _mat_aura_verde_santuario: ShaderMaterial = null
var _nodo_sync_aura_santuario: Node = null
var escudo_santuario_vital_activo: bool = false
var puntos_escudo_santuario_vital: float = 0.0
var _visual_escudo_santuario: Node2D = null

func _obtener_sprite_base_visual() -> CanvasItem:
	var s: CanvasItem = get_node_or_null("Visual/AnimatedSprite2D")
	if s == null or not s.visible:
		s = get_node_or_null("Visual/Sprite2D")
	if s == null:
		s = sprite_personaje
	return s

func _actualizar_parametros_aura_verde_santuario() -> void:
	if _mat_aura_verde_santuario == null or not is_instance_valid(_sprite_aura_verde_santuario):
		return
	var es_anim: bool = _sprite_aura_verde_santuario is AnimatedSprite2D
	var es_lyra: bool = "lyra" in nombre_heroe.to_lower()
	# Si el héroe tiene contorno blanco (seleccionado) o sobrecarga, empujamos el aura verde por fuera
	var tiene_aura_interna: bool = esta_seleccionado or sobrecarga_final_activa
	var base_min: float = (38.0 if es_lyra else 26.0) if es_anim else 1.8
	var base_max: float = (55.0 if es_lyra else 38.0) if es_anim else 3.0
	var extra_min: float = (36.0 if es_anim else 2.2) if tiene_aura_interna else 0.0
	var extra_max: float = (42.0 if es_anim else 2.6) if tiene_aura_interna else 0.0
	_mat_aura_verde_santuario.set_shader_parameter("color_aura", Color(0.05, 0.90, 0.15, 1.0))
	_mat_aura_verde_santuario.set_shader_parameter("grosor_min", base_min + extra_min)
	_mat_aura_verde_santuario.set_shader_parameter("grosor_max", base_max + extra_max)
	_mat_aura_verde_santuario.set_shader_parameter("velocidad_pulso", 3.0)
	_mat_aura_verde_santuario.set_shader_parameter("intensidad_brillo", 1.35 if es_lyra else 1.25)

func _sincronizar_clon_aura_verde() -> void:
	var orig := _obtener_sprite_base_visual()
	if orig == null or not is_instance_valid(_sprite_aura_verde_santuario):
		return
	if orig is AnimatedSprite2D and _sprite_aura_verde_santuario is AnimatedSprite2D:
		var a_orig := orig as AnimatedSprite2D
		var a_clon := _sprite_aura_verde_santuario as AnimatedSprite2D
		a_clon.sprite_frames = a_orig.sprite_frames
		if a_clon.animation != a_orig.animation:
			a_clon.animation = a_orig.animation
		a_clon.frame = a_orig.frame
		a_clon.frame_progress = a_orig.frame_progress
		a_clon.offset = a_orig.offset
		a_clon.flip_h = a_orig.flip_h
		a_clon.flip_v = a_orig.flip_v
		a_clon.position = a_orig.position
		a_clon.rotation = a_orig.rotation
		a_clon.scale = a_orig.scale
	elif orig is Sprite2D and _sprite_aura_verde_santuario is Sprite2D:
		var s_orig := orig as Sprite2D
		var s_clon := _sprite_aura_verde_santuario as Sprite2D
		s_clon.texture = s_orig.texture
		s_clon.offset = s_orig.offset
		s_clon.flip_h = s_orig.flip_h
		s_clon.flip_v = s_orig.flip_v
		s_clon.position = s_orig.position
		s_clon.rotation = s_orig.rotation
		s_clon.scale = s_orig.scale
	_actualizar_parametros_aura_verde_santuario()

func _asegurar_aura_verde_santuario() -> void:
	if is_instance_valid(_sprite_aura_verde_santuario):
		return
	var orig := _obtener_sprite_base_visual()
	if orig == null or orig.get_parent() == null:
		return
	var clon: CanvasItem = null
	if orig is AnimatedSprite2D:
		clon = AnimatedSprite2D.new()
		(clon as AnimatedSprite2D).texture_filter = (orig as AnimatedSprite2D).texture_filter
	elif orig is Sprite2D:
		clon = Sprite2D.new()
		(clon as Sprite2D).texture_filter = (orig as Sprite2D).texture_filter
	else:
		return
	clon.name = "AuraVerdeSantuarioVitalShader"
	clon.show_behind_parent = false
	clon.z_index = orig.z_index
	if orig is AnimatedSprite2D and clon is AnimatedSprite2D:
		(clon as AnimatedSprite2D).centered = (orig as AnimatedSprite2D).centered
	elif orig is Sprite2D and clon is Sprite2D:
		(clon as Sprite2D).centered = (orig as Sprite2D).centered
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/aura_desatada.gdshader")
	clon.material = mat
	_mat_aura_verde_santuario = mat
	_sprite_aura_verde_santuario = clon
	var padre := orig.get_parent()
	padre.add_child(clon)
	padre.move_child(clon, 0)
	_sincronizar_clon_aura_verde()

func aplicar_santuario_vital_aura(duracion: float = 0.75) -> void:
	temporizador_santuario_vital_aura = maxf(temporizador_santuario_vital_aura, duracion)
	_asegurar_aura_verde_santuario()
	if is_instance_valid(_sprite_aura_verde_santuario):
		_sprite_aura_verde_santuario.visible = true
		_sincronizar_clon_aura_verde()
	if _nodo_sync_aura_santuario == null:
		_nodo_sync_aura_santuario = self
		_procesar_tick_aura_verde()

func _procesar_tick_aura_verde() -> void:
	if not is_instance_valid(self) or not is_inside_tree():
		return
	if temporizador_santuario_vital_aura <= 0.0:
		if is_instance_valid(_sprite_aura_verde_santuario):
			_sprite_aura_verde_santuario.visible = false
		_nodo_sync_aura_santuario = null
		return
	temporizador_santuario_vital_aura = maxf(0.0, temporizador_santuario_vital_aura - 0.05)
	_sincronizar_clon_aura_verde()
	var t := get_tree().create_timer(0.05)
	t.timeout.connect(_procesar_tick_aura_verde)


func aplicar_escudo_santuario_vital(cantidad_exceso: float) -> void:
	# No acumulativo: si ya tiene el escudo de Santuario Vital, no se reemplaza ni aumenta
	if escudo_santuario_vital_activo or cantidad_exceso <= 0.5:
		return
	escudo_santuario_vital_activo = true
	puntos_escudo_santuario_vital = cantidad_exceso
	if not is_instance_valid(_visual_escudo_santuario):
		var radio: float = 42.0 if (id_heroe == "macrofago" or id_heroe == "phagos") else 38.0
		var centro_y: float = -22.0 if (id_heroe == "macrofago" or id_heroe == "phagos") else -20.0
		var nodo := Node2D.new()
		nodo.name = "EscudoAzulSantuarioVital"
		nodo.position = Vector2(0.0, centro_y)
		nodo.z_index = 6
		var relleno := Polygon2D.new()
		var pts := PackedVector2Array()
		for i in range(36):
			var a := float(i) * TAU / 36.0
			pts.append(Vector2(cos(a) * radio, sin(a) * radio))
		relleno.polygon = pts
		relleno.color = Color(0.25, 0.65, 1.0, 0.24)
		nodo.add_child(relleno)
		var borde := Line2D.new()
		borde.closed = true
		borde.width = 3.0
		borde.default_color = Color(0.10, 0.45, 1.0, 0.95)
		borde.points = pts
		nodo.add_child(borde)
		add_child(nodo)
		_visual_escudo_santuario = nodo
	_visual_escudo_santuario.visible = true


func desactivar_escudo_santuario_vital() -> void:
	escudo_santuario_vital_activo = false
	puntos_escudo_santuario_vital = 0.0
	if is_instance_valid(_visual_escudo_santuario):
		_visual_escudo_santuario.visible = false


var _indicador_cd_catalisis: Node2D = null
var _tween_cd_catalisis: Tween = null

func mostrar_indicador_cd_catalisis(duracion: float = 1.6) -> void:
	if not is_instance_valid(_indicador_cd_catalisis):
		var cont := Node2D.new()
		cont.name = "IndicadorCDCatalisis"
		cont.position = Vector2(0.0, -56.0)
		cont.z_index = 32
		var flecha := Polygon2D.new()
		flecha.polygon = PackedVector2Array([
			Vector2(-13.0, -10.0),
			Vector2(-3.0, 1.0),
			Vector2(-8.0, 1.0),
			Vector2(-8.0, 8.0),
			Vector2(-18.0, 8.0),
			Vector2(-18.0, 1.0),
			Vector2(-23.0, 1.0)
		])
		flecha.color = Color(0.35, 1.0, 0.90, 1.0)
		cont.add_child(flecha)
		var lbl := Label.new()
		lbl.text = "CD"
		lbl.position = Vector2(-1.0, -10.0)
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.95, 1.0))
		lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.12, 0.12, 1.0))
		lbl.add_theme_constant_override("outline_size", 4)
		cont.add_child(lbl)
		add_child(cont)
		_indicador_cd_catalisis = cont
	_indicador_cd_catalisis.visible = true
	if _tween_cd_catalisis != null and _tween_cd_catalisis.is_valid():
		_tween_cd_catalisis.kill()
	_tween_cd_catalisis = create_tween()
	_tween_cd_catalisis.tween_interval(duracion)
	_tween_cd_catalisis.tween_callback(func():
		if is_instance_valid(_indicador_cd_catalisis):
			_indicador_cd_catalisis.visible = false
	)


var _bono_ataque_egida_enzimatica: float = 0.0

## Aplica el Escudo de Emergencia y Aumento de Velocidad de la pasiva "Resonancia Vital" de Aura.
## Evolución "Égida Enzimática": además aumenta el daño mientras dure el escudo y explota en rojo al terminar.
func aplicar_resonancia_vital(duracion: float = 4.0, bono_vel: float = 0.15, es_verde_cadena: bool = false) -> void:
	tiene_escudo_emergencia = true
	temporizador_escudo_emergencia = duracion
	temporizador_buff_velocidad = duracion
	bono_velocidad_resonancia = bono_vel

	# Bono de daño (+20% ATK) mientras dure el escudo si la evolución Égida Enzimática está desbloqueada
	if _bono_ataque_egida_enzimatica > 0.0:
		poder_ataque = maxf(poder_ataque_base, poder_ataque - _bono_ataque_egida_enzimatica)
		_bono_ataque_egida_enzimatica = 0.0
	var egida_activa: bool = GestorGlobal != null and GestorGlobal.has_method("esta_evolucion_habilidad_activa") and GestorGlobal.esta_evolucion_habilidad_activa("dendritica", "segunda_activable")
	if egida_activa:
		_bono_ataque_egida_enzimatica = poder_ataque * 0.20
		poder_ataque += _bono_ataque_egida_enzimatica

	_inicializar_escudo_visual()
	if escudo_visual != null:
		escudo_visual.visible = true
		escudo_visual.modulate.a = 1.0
		var relleno: Polygon2D = escudo_visual.get_node_or_null("RellenoEscudo") as Polygon2D
		if relleno != null:
			relleno.color = Color(0.20, 0.95, 0.42, 0.34) if es_verde_cadena else Color(0.22, 0.72, 1.0, 0.32)


func _detonar_egida_enzimatica() -> void:
	if not is_inside_tree():
		return
	var radio_exp: float = 135.0
	var escena_raiz = _obtener_escena_actual()
	if escena_raiz != null:
		var onda := Line2D.new()
		onda.width = 5.0
		onda.closed = true
		onda.default_color = Color(1.0, 0.18, 0.18, 0.92)
		var pts := PackedVector2Array()
		for i in range(24):
			var a := float(i) * TAU / 24.0
			pts.append(Vector2(cos(a) * 16.0, sin(a) * 16.0))
		onda.points = pts
		onda.global_position = global_position
		onda.z_index = 14
		escena_raiz.add_child(onda)
		var tw := onda.create_tween().set_parallel(true)
		tw.tween_property(onda, "scale", Vector2(radio_exp / 16.0, radio_exp / 16.0), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(onda, "modulate:a", 0.0, 0.32)
		tw.chain().tween_callback(onda.queue_free)
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e is Node2D and is_instance_valid(e) and not e.is_queued_for_deletion():
			if global_position.distance_to((e as Node2D).global_position) <= radio_exp:
				if e.has_method("aplicar_vulnerabilidad_enzimatica"):
					e.aplicar_vulnerabilidad_enzimatica(4.0)


func procesar_resonancia_vital_buffs(delta: float) -> void:
	if tiene_escudo_emergencia:
		temporizador_escudo_emergencia -= delta
		if temporizador_escudo_emergencia <= 0.0:
			temporizador_escudo_emergencia = 0.0
			tiene_escudo_emergencia = false
			if _bono_ataque_egida_enzimatica > 0.0:
				poder_ataque = maxf(poder_ataque_base, poder_ataque - _bono_ataque_egida_enzimatica)
				_bono_ataque_egida_enzimatica = 0.0
			if GestorGlobal != null and GestorGlobal.has_method("esta_evolucion_habilidad_activa") and GestorGlobal.esta_evolucion_habilidad_activa("dendritica", "segunda_activable"):
				_detonar_egida_enzimatica()
			if not escudo_activo and escudo_visual != null and not es_inmune_al_dano:
				escudo_visual.visible = false
				escudo_visual.scale = Vector2.ONE
				var relleno: Polygon2D = escudo_visual.get_node_or_null("RellenoEscudo") as Polygon2D
				if relleno != null:
					relleno.material = null
					relleno.color = Color(0.22, 0.72, 1.0, 0.32)
		else:
			# Animación visual: palpitación suave constante y parpadeo de alerta antes de expirar (< 1.2s)
			if escudo_visual != null and escudo_visual.visible:
				var tiempo_msec = Time.get_ticks_msec()
				# Palpitación rítmica del tamaño del círculo (entre 0.96 y 1.05)
				var factor_pulso: float = 1.0 + sin(tiempo_msec * 0.006) * 0.05
				escudo_visual.scale = Vector2(factor_pulso, factor_pulso)

				# Si le queda poco tiempo (menos de 1.2 segundos), parpadea
				if temporizador_escudo_emergencia < 1.2:
					# Oscilación rápida entre visible/oculto o alfa (parpadeo a ~8 Hz)
					var parpadeo_on: bool = int(tiempo_msec * 0.016) % 2 == 0
					escudo_visual.modulate.a = 1.0 if parpadeo_on else 0.2
				else:
					escudo_visual.modulate.a = 1.0

	if bono_velocidad_resonancia > 0.0:
		temporizador_buff_velocidad -= delta
		if temporizador_buff_velocidad <= 0.0:
			temporizador_buff_velocidad = 0.0
			bono_velocidad_resonancia = 0.0


# ==============================================================================
# CONFIGURACIÓN DINÁMICA: configurar_con_datos(datos)
# ==============================================================================
# Qué hace: Inyecta los datos de atributos y estadísticas desde un Diccionario proveniente de GestorGlobal.
# Para qué sirve: Permite que una instancia genérica de Heroe.tscn adopte las estadísticas de Lyra,
#                 Macrófago o cualquier otro personaje celular definido en el catálogo persistente.
# Cómo funciona:
# 1. Recibe un diccionario con pares clave-valor (ej. "nombre", "vida_maxima", "ataque", etc.).
# 2. Asigna cada valor a las variables del héroe utilizando el método seguro .get() con valores por defecto.
# 3. Restablece la vida actual al máximo y actualiza los elementos visuales de la interfaz en pantalla.
func configurar_con_datos(datos: Dictionary) -> void:
	# Verificamos si el diccionario contiene datos válidos antes de proceder.
	if datos.is_empty():
		return
	
	# Extraemos y asignamos las propiedades del héroe con respaldo de valores actuales.
	id_heroe = datos.get("id", id_heroe)
	nombre_heroe = datos.get("nombre", nombre_heroe)
	rol_heroe = datos.get("rol", rol_heroe)
	vida_maxima = float(datos.get("vida_maxima", vida_maxima))
	poder_ataque = float(datos.get("ataque", poder_ataque))
	defensa = float(datos.get("defensa", defensa))
	alcance_cuerpo_a_cuerpo = float(datos.get("alcance_cuerpo_a_cuerpo", alcance_cuerpo_a_cuerpo))
	alcance_distancia = float(datos.get("alcance_distancia", alcance_distancia))
	nombre_habilidad = datos.get("nombre_habilidad", nombre_habilidad)
	tiempo_recarga_habilidad = float(datos.get("tiempo_recarga_habilidad", tiempo_recarga_habilidad))

	# Aplicar escalado por nivel y puntos de habilidad desde GestorGlobal:
	aplicar_progresion_de_nivel()

	# FASE 10 & 11: Reaplicar bonificaciones de equipamiento tras actualizar id y estadísticas base:
	aplicar_bonificaciones_equipamiento()

	# Inicializamos la vida actual al valor de vida máxima total resultante
	vida_actual = vida_maxima

	# Actualizamos los valores base de combate para el multiplicador de Desatada:
	poder_ataque_base = poder_ataque
	tiempo_ataques_base = tiempo_entre_ataques
	velocidad_movimiento_base = velocidad_movimiento

	# Si es Lyra, configuramos el modo inicial de su brazo orgánico en reposo:
	if es_lyra():
		cambiar_modo_combate(ModoCombate.REPOSO)
	else:
		if mano_ballesta != null:
			mano_ballesta.visible = false
		if mano_daga != null:
			mano_daga.visible = false
	
	# Refrescamos la interfaz gráfica (barra de vida y nombre en etiqueta) con los nuevos datos.
	actualizar_interfaz_visual()


# ==============================================================================
# ORDEN DE MOVIMIENTO TÁCTICO: ordenar_movimiento_a(nuevo_destino)
# ==============================================================================
# Qué hace:
# Asigna las coordenadas de destino al héroe, actualiza la propiedad 'target_position'
# del AgenteNavegacion e inicia el desplazamiento cinemático.
#
# Para qué sirve en el contexto del juego:
# Permite que el gestor de nivel (NivelBatalla) envíe la orden de movimiento derivada
# del clic del jugador en el lecho vascular, activando el cálculo inteligente de rutas.
#
# Cómo funciona:
# 1. Recibe un Vector2 con la posición global del clic en el escenario.
# 2. Asigna las coordenadas a 'posicion_objetivo'.
# 3. Asigna 'agente_navegacion.target_position = nuevo_destino' para que el NavigationServer2D
#    actualice internamente el grafo de navegación poligonal.
# 4. Activa 'esta_moviendose = true' para que _physics_process ejecute la traslación.
func ordenar_movimiento_a(nuevo_destino: Vector2) -> void:
	_destinos_movimiento_pendientes.clear()
	if not _validar_orden_movimiento():
		return
	_iniciar_orden_movimiento(nuevo_destino)


func ordenar_movimiento_por_puntos(puntos: Array[Vector2]) -> void:
	_destinos_movimiento_pendientes.clear()
	if puntos.is_empty() or not _validar_orden_movimiento():
		return
	for indice in range(1, puntos.size()):
		_destinos_movimiento_pendientes.append(puntos[indice])
	_iniciar_orden_movimiento(puntos[0])


func _validar_orden_movimiento() -> bool:
	if esta_inmovilizado or temporizador_aturdimiento_elite > 0.0:
		print("[Heroe] ", name, " está incapacitado y no puede moverse.")
		return false
	return true


func _iniciar_orden_movimiento(nuevo_destino: Vector2) -> void:
	print("[Heroe] Héroe ", name, " recibiendo orden de moverse a: ", nuevo_destino)
	posicion_objetivo = nuevo_destino
	_tiempo_sin_avance = 0.0
	_ultima_posicion_avance = global_position
	_ultima_dist_objetivo = global_position.distance_to(nuevo_destino)
	
	# Sincronizamos el agente de navegación con el nuevo destino global:
	if agente_navegacion != null:
		agente_navegacion.target_position = nuevo_destino
	
	esta_moviendose = true


# ==============================================================================
# GESTIÓN DE SELECCIÓN ACTIVA: establecer_seleccionado(estado)
# ==============================================================================
# Qué hace: Modifica el estado de selección de este héroe y actualiza su retroalimentación gráfica.
# Para qué sirve: Resaltar al héroe activo y permitirle responder a las órdenes del jugador.
# Cómo funciona:
# 1. Asigna el booleano 'estado' a la variable 'esta_seleccionado'.
# 2. Modula el color del personaje (dorado brillante si está seleccionado, blanco natural si no).
func establecer_seleccionado(estado: bool) -> void:
	esta_seleccionado = estado
	
	# Retroalimentación visual en el personaje:
	# 1. Visibilidad del círculo de selección ubicado en la base del héroe.
	if circulo_seleccion != null:
		circulo_seleccion.visible = esta_seleccionado

	# 1.5 Contorno blanco al estar seleccionado (si no tiene Sobrecarga Final activa)
	if not sobrecarga_final_activa:
		var nodo_sprite: CanvasItem = get_node_or_null("Visual/AnimatedSprite2D")
		if nodo_sprite == null or not nodo_sprite.visible:
			nodo_sprite = get_node_or_null("Visual/Sprite2D")
		if nodo_sprite == null:
			nodo_sprite = sprite_personaje
		if nodo_sprite != null and is_instance_valid(nodo_sprite):
			if esta_seleccionado:
				var mat_sel := ShaderMaterial.new()
				mat_sel.shader = load("res://shaders/aura_desatada.gdshader")
				mat_sel.set_shader_parameter("color_aura", Color(1.0, 1.0, 1.0, 1.0))
				var es_anim: bool = nodo_sprite is AnimatedSprite2D
				var es_lyra: bool = "lyra" in nombre_heroe.to_lower()
				mat_sel.set_shader_parameter("grosor_min", (38.0 if es_lyra else 26.0) if es_anim else 1.8)
				mat_sel.set_shader_parameter("grosor_max", (55.0 if es_lyra else 38.0) if es_anim else 3.0)
				mat_sel.set_shader_parameter("velocidad_pulso", 3.0)
				mat_sel.set_shader_parameter("intensidad_brillo", 2.5 if es_lyra else 2.0)
				nodo_sprite.material = mat_sel
			else:
				nodo_sprite.material = null

	# 1.6 Escala sutil del nodo Visual al estar seleccionado (preservando orientación X)
	var nodo_visual: Node2D = get_node_or_null("Visual")
	if nodo_visual != null:
		var signo_x: float = -1.0 if nodo_visual.scale.x < 0.0 else 1.0
		var mag: float = 1.12 if esta_seleccionado else 1.0
		nodo_visual.scale = Vector2(mag * signo_x, mag)
	
	# 2. Modulación de brillo/tinte del personaje:
	# Si está invisible, mantenemos su translucidez distintiva
	if esta_invisible:
		modulate.a = 0.20
		return

	# Si está seleccionado, aumentamos el brillo con un tinte dorado/celestial.
	# Si no lo está, vuelve a su coloración normal sin modulación (Color.WHITE).
	if esta_seleccionado:
		modulate = Color.WHITE
	else:
		modulate = Color.WHITE


# ==============================================================================
# FUNCIÓN AUXILIAR: actualizar_interfaz_visual()
# ==============================================================================
# Qué hace: Refresca los valores visuales de la barra de vida y la etiqueta de texto flotante.
# Para qué sirve: Mantiene la retroalimentación visual sincronizada con los datos del héroe.
# Cómo funciona: Modifica las propiedades max_value, value y text de los nodos de interfaz (UI).
func actualizar_interfaz_visual() -> void:
	# Configuramos el valor máximo y actual de la ProgressBar y su barra fantasma de daño.
	if barra_vida:
		_asegurar_barra_fantasma()
		barra_vida.max_value = vida_maxima
		barra_vida.value = vida_actual
		if _barra_fantasma != null:
			_barra_fantasma.max_value = vida_maxima
			if _vida_anterior_barra < 0.0:
				_barra_fantasma.value = vida_actual
			elif vida_actual < _vida_anterior_barra:
				if _tween_barra_fantasma != null and _tween_barra_fantasma.is_valid():
					_tween_barra_fantasma.kill()
				_tween_barra_fantasma = create_tween()
				_tween_barra_fantasma.tween_interval(0.18)
				_tween_barra_fantasma.tween_property(_barra_fantasma, "value", vida_actual, 0.45)\
					.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			elif vida_actual > _vida_anterior_barra:
				if _tween_barra_fantasma != null and _tween_barra_fantasma.is_valid():
					_tween_barra_fantasma.kill()
				_barra_fantasma.value = vida_actual
			_vida_anterior_barra = vida_actual
		_actualizar_pulso_vida_baja()
	
	# Mostramos el nombre del héroe y su nivel formateados en el Label.
	if etiqueta_texto:
		etiqueta_texto.text = "%s (Nv. %d)" % [nombre_heroe, nivel]
		etiqueta_texto.visible = false


func _asegurar_barra_fantasma() -> void:
	if barra_vida == null or _barra_fantasma != null:
		return
	var padre: Node = barra_vida.get_parent()
	if padre == null:
		return

	_barra_fantasma = ProgressBar.new()
	_barra_fantasma.name = "BarraVidaFantasma"
	_barra_fantasma.show_percentage = false
	_barra_fantasma.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra_fantasma.position = barra_vida.position
	_barra_fantasma.size = barra_vida.size
	_barra_fantasma.max_value = vida_maxima
	_barra_fantasma.value = vida_actual

	var estilo_fondo := StyleBoxFlat.new()
	estilo_fondo.bg_color = Color(0.08, 0.08, 0.10, 0.85)
	estilo_fondo.set_corner_radius_all(2)
	_barra_fantasma.add_theme_stylebox_override("background", estilo_fondo)

	var estilo_fantasma := StyleBoxFlat.new()
	estilo_fantasma.bg_color = Color(1.0, 0.88, 0.35, 0.95)
	estilo_fantasma.set_corner_radius_all(2)
	_barra_fantasma.add_theme_stylebox_override("fill", estilo_fantasma)

	_estilo_fill_vida = StyleBoxFlat.new()
	_estilo_fill_vida.bg_color = Color(0.22, 0.85, 0.42, 1.0)
	_estilo_fill_vida.set_corner_radius_all(2)
	barra_vida.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	barra_vida.add_theme_stylebox_override("fill", _estilo_fill_vida)

	padre.add_child(_barra_fantasma)
	padre.move_child(_barra_fantasma, barra_vida.get_index())


func _actualizar_pulso_vida_baja() -> void:
	if _estilo_fill_vida == null:
		return
	if _estado_blindado_barra or inmunidad_santuario_activa:
		if _pulso_vida_baja_activo:
			_pulso_vida_baja_activo = false
			if _tween_pulso_vida_baja != null and _tween_pulso_vida_baja.is_valid():
				_tween_pulso_vida_baja.kill()
		return
	var en_critico: bool = vida_actual > 0.0 and vida_maxima > 0.0 and (vida_actual / vida_maxima) <= 0.25
	if en_critico and not _pulso_vida_baja_activo:
		_pulso_vida_baja_activo = true
		if _tween_pulso_vida_baja != null and _tween_pulso_vida_baja.is_valid():
			_tween_pulso_vida_baja.kill()
		_estilo_fill_vida.bg_color = Color(0.95, 0.18, 0.20, 1.0)
		_tween_pulso_vida_baja = create_tween().set_loops()
		_tween_pulso_vida_baja.tween_property(_estilo_fill_vida, "bg_color", Color(1.0, 0.52, 0.15, 1.0), 0.35)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_tween_pulso_vida_baja.tween_property(_estilo_fill_vida, "bg_color", Color(0.95, 0.18, 0.20, 1.0), 0.35)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	elif not en_critico and _pulso_vida_baja_activo:
		_pulso_vida_baja_activo = false
		if _tween_pulso_vida_baja != null and _tween_pulso_vida_baja.is_valid():
			_tween_pulso_vida_baja.kill()
		_estilo_fill_vida.bg_color = Color(0.22, 0.85, 0.42, 1.0)


func _actualizar_barra_blindada() -> void:
	if barra_vida == null:
		return
	_asegurar_barra_fantasma()
	var blindado: bool = inmunidad_santuario_activa and vida_actual > 0.0
	_estado_blindado_barra = blindado
	if blindado and _armadura_barra_visual == null:
		var overlay := ColorRect.new()
		overlay.name = "ArmaduraMetalicaVisual"
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var sh := load("res://shaders/barra_blindada.gdshader")
		if sh != null:
			var mat := ShaderMaterial.new()
			mat.shader = sh
			overlay.material = mat
		barra_vida.add_child(overlay)
		_armadura_barra_visual = overlay

	if _estilo_fill_vida != null:
		if blindado:
			if _tween_pulso_vida_baja != null and _tween_pulso_vida_baja.is_valid():
				_tween_pulso_vida_baja.kill()
			_pulso_vida_baja_activo = false
			_estilo_fill_vida.bg_color = Color(0.56, 0.68, 0.78, 1.0)
			_estilo_fill_vida.set_border_width_all(1)
			_estilo_fill_vida.border_color = Color(0.90, 0.97, 1.0, 1.0)
		else:
			_estilo_fill_vida.set_border_width_all(0)
			_estilo_fill_vida.bg_color = Color(0.22, 0.85, 0.42, 1.0)
			_actualizar_pulso_vida_baja()

	if _armadura_barra_visual != null and is_instance_valid(_armadura_barra_visual):
		_armadura_barra_visual.visible = blindado


func _procesar_fx_crono_heroe(delta: float) -> void:
	if vida_actual <= 0.0 or not is_inside_tree():
		return
	var g_cr := get_node_or_null("/root/GestorGlobal")
	if g_cr == null or g_cr.get("crono_desatada_activa") != true:
		_timer_trazo_crono = 0.0
		_timer_afterimage_crono = 0.0
		return
	var vel_len: float = velocity.length()
	if vel_len < 15.0:
		return
	var padre := get_parent()
	if padre == null:
		return

	_timer_trazo_crono -= delta
	if _timer_trazo_crono <= 0.0:
		_timer_trazo_crono = 0.045
		var dir_atras: Vector2 = -velocity.normalized()
		var perp: Vector2 = dir_atras.orthogonal()
		for _j in range(2):
			var linea := Line2D.new()
			linea.z_index = z_index - 1
			linea.width = randf_range(4.0, 6.5)
			linea.begin_cap_mode = Line2D.LINE_CAP_ROUND
			linea.end_cap_mode = Line2D.LINE_CAP_ROUND
			var wc := Curve.new()
			wc.add_point(Vector2(0.0, 0.25))
			wc.add_point(Vector2(0.45, 1.0))
			wc.add_point(Vector2(1.0, 0.0))
			linea.width_curve = wc
			var grad := Gradient.new()
			grad.set_color(0, Color(0.45, 0.90, 1.0, 0.0))
			grad.add_point(0.35, Color(0.60, 0.78, 1.0, 0.55))
			grad.set_color(1, Color(0.78, 0.50, 1.0, 0.0))
			linea.gradient = grad
			var offset_ini: Vector2 = Vector2(randf_range(-10.0, 10.0), randf_range(-24.0, -4.0))
			var largo: float = randf_range(34.0, 62.0)
			var pts := PackedVector2Array()
			var fase: float = randf() * TAU
			var amp: float = randf_range(5.0, 11.0)
			for p_i in range(6):
				var u: float = float(p_i) / 5.0
				var ondulacion: float = sin(u * PI * 2.2 + fase) * amp + randf_range(-3.0, 3.0)
				pts.append(global_position + offset_ini + dir_atras * (largo * u) + perp * ondulacion)
			linea.points = pts
			padre.add_child(linea)
			var tw_l := linea.create_tween()
			tw_l.set_parallel(true)
			tw_l.tween_property(linea, "modulate:a", 0.0, 0.26)
			tw_l.tween_property(linea, "width", linea.width * 1.6, 0.26)
			tw_l.chain().tween_callback(linea.queue_free)

	_timer_afterimage_crono -= delta
	if _timer_afterimage_crono <= 0.0:
		_timer_afterimage_crono = 0.11
		var anim_sp := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if anim_sp == null:
			anim_sp = get_node_or_null("Visual/AnimatedSprite2D") as AnimatedSprite2D
		var tex_ghost: Texture2D = null
		var flip_g: bool = false
		var scale_g: Vector2 = Vector2.ONE
		var offset_g: Vector2 = Vector2.ZERO
		if anim_sp != null and anim_sp.sprite_frames != null:
			tex_ghost = anim_sp.sprite_frames.get_frame_texture(anim_sp.animation, anim_sp.frame)
			flip_g = anim_sp.flip_h
			scale_g = anim_sp.global_scale
			offset_g = anim_sp.global_position - global_position
		elif sprite_personaje != null and sprite_personaje.texture != null:
			tex_ghost = sprite_personaje.texture
			flip_g = sprite_personaje.flip_h
			scale_g = sprite_personaje.global_scale
			offset_g = sprite_personaje.global_position - global_position
		if tex_ghost != null:
			var ghost := Sprite2D.new()
			ghost.texture = tex_ghost
			ghost.flip_h = flip_g
			ghost.scale = scale_g
			ghost.global_position = global_position + offset_g
			ghost.z_index = z_index - 1
			ghost.modulate = Color(0.55, 0.85, 1.0, 0.30)
			padre.add_child(ghost)
			var tw_g := ghost.create_tween()
			tw_g.tween_property(ghost, "modulate:a", 0.0, 0.22)
			tw_g.tween_callback(ghost.queue_free)


## Ilumina temporalmente la barra de vida en un tono rojizo claro brillante cuando el héroe es golpeado
func iluminar_barra_vida_dano() -> void:
	if barra_vida == null:
		return

	if _tween_destello_barra_vida and _tween_destello_barra_vida.is_valid():
		_tween_destello_barra_vida.kill()

	# Color rojizo claro brillante: tinte rojo claro con alta luminosidad
	barra_vida.modulate = Color(2.2, 0.55, 0.55, 1.0)

	_tween_destello_barra_vida = create_tween()
	# Transición suave de regreso al color base en 0.22s
	_tween_destello_barra_vida.tween_property(barra_vida, "modulate", Color.WHITE, 0.22)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# ==============================================================================
# FASE 6 - TAREA 1: SISTEMA BASE DE HABILIDADES ACTIVAS
# ==============================================================================

# ==============================================================================
# CONTROL DE ENFRIAMIENTO: procesar_enfriamiento_habilidad(delta)
# ==============================================================================
# Qué hace:
# Actualiza el temporizador de recarga de la habilidad en cada fotograma físico.
#
# Para qué sirve en el contexto del juego:
# Permite que la habilidad recupere su disponibilidad gradualmente tras haber sido ejecutada,
# notificando a los sistemas externos (como la interfaz de usuario) cuando vuelve a estar lista.
#
# Cómo funciona:
# 1. Comprueba si la habilidad está en recarga (habilidad_lista == false).
# 2. Si está en recarga, resta el tiempo transcurrido (delta) a 'tiempo_recarga_actual'.
# 3. Al llegar a cero o menos (tiempo_recarga_actual <= 0.0), restablece el contador a 0.0,
#    marca 'habilidad_lista = true' y emite la señal 'habilidad_disponible'.
func procesar_enfriamiento_habilidad(delta: float) -> void:
	# Verificamos si la habilidad está actualmente en periodo de enfriamiento:
	if not habilidad_lista:
		# Restamos el delta del fotograma al contador de enfriamiento:
		tiempo_recarga_actual -= delta
		
		# Comprobamos si el tiempo de recarga ha finalizado:
		if tiempo_recarga_actual <= 0.0:
			tiempo_recarga_actual = 0.0
			habilidad_lista = true
			# Emitimos la señal para informar a la interfaz o sistemas interesados que la habilidad está lista:
			habilidad_disponible.emit(nombre_habilidad)


# ==============================================================================
# FUNCIÓN BASE DE ACTIVACIÓN: activar_habilidad()
# ==============================================================================
# Qué hace:
# Valida la disponibilidad e inicia el ciclo de ejecución de la habilidad activa del héroe.
#
# Para qué sirve en el contexto del juego:
# Proporciona el punto de entrada unificado y seguro para que botones de la UI, atajos de teclado
# o sistemas de juego disparen la habilidad del personaje, garantizando que se respeten los enfriamientos.
#
# Cómo funciona:
# 1. Evalúa si la habilidad está lista ('habilidad_lista == true') y si el héroe está vivo.
# 2. Si no está disponible, retorna falso inmediatamente impidiendo su uso prematuro.
# 3. Si está disponible, cambia 'habilidad_lista = false' e inicia 'tiempo_recarga_actual = tiempo_recarga_habilidad'.
# 4. Emite la señal 'habilidad_activada' transmitiendo el nombre y tiempo de enfriamiento.
# 5. Invoca la función virtual 'ejecutar_efecto_habilidad()', la cual será sobreescrita o especializada
#    por cada héroe (Lyra, Phagos, Aura) en las siguientes tareas.
# 6. Devuelve 'true' confirmando que la habilidad fue disparada con éxito.
func activar_habilidad() -> bool:
	if acciones_desactivadas or modo_marcha_victoria or temporizador_aturdimiento_elite > 0.0:
		return false

	# Verificamos que el héroe esté con vida y la habilidad esté lista para usarse:
	if vida_actual <= 0.0 or not habilidad_lista:
		return false

	# Marcamos la habilidad como no disponible e inicializamos su tiempo de recarga:
	habilidad_lista = false
	tiempo_recarga_actual = tiempo_recarga_habilidad

	# Emitimos la señal avisando a la interfaz y observadores:
	habilidad_activada.emit(nombre_habilidad, tiempo_recarga_habilidad)

	# Invocamos la lógica específica del efecto de la habilidad:
	ejecutar_efecto_habilidad()

	return true


# ==============================================================================
# FUNCIÓN BASE DE ACTIVACIÓN SECUNDARIA: activar_segunda_habilidad()
# ==============================================================================
# Qué hace: Punto de entrada virtual para la segunda habilidad activable e independiente.
# Cada héroe (Lyra, Phagos, Aura) la sobreescribe con su lógica específica.
func activar_segunda_habilidad() -> bool:
	return false


# ==============================================================================
# PROCESAMIENTO DEL ESCUDO DE PHAGOS: procesar_duracion_escudo(delta)
# ==============================================================================
# Qué hace:
# Descuenta el temporizador de duración del escudo de absorción de Phagos y lo desactiva al terminar.
#
# Para qué sirve en el contexto del juego:
# Limitar temporalmente la mitigación de daño y restaurar el estado normal del héroe tanque.
#
# Cómo funciona:
# 1. Comprueba si 'escudo_activo' es verdadero.
# 2. Descuenta delta de 'temporizador_escudo'.
# 3. Al llegar a cero, desactiva el escudo, oculta el nodo 'EscudoVisual' y restablece la modulación de color.
func procesar_duracion_escudo(delta: float) -> void:
	if escudo_activo:
		temporizador_escudo -= delta
		if temporizador_escudo <= 0.0:
			desactivar_escudo_phagos()
		else:
			# Si le queda poco tiempo (menos de 1.2 segundos), parpadea el escudo de respaldo
			if escudo_visual != null and escudo_visual.visible:
				if temporizador_escudo < 1.2:
					var parpadeo_on: bool = int(Time.get_ticks_msec() * 0.016) % 2 == 0
					escudo_visual.modulate.a = 1.0 if parpadeo_on else 0.2
				else:
					escudo_visual.modulate.a = 1.0


# ==============================================================================
# DESACTIVACIÓN DE ESCUDO: desactivar_escudo_phagos()
# ==============================================================================
# Qué hace:
# Apaga el estado de escudo y su representación visual en pantalla.
#
# Para qué sirve en el contexto del juego:
# Finalizar limpiamente el efecto defensivo tras cumplirse su tiempo de duración.
#
# Cómo funciona:
# 1. Asigna 'escudo_activo = false' y 'temporizador_escudo = 0.0'.
# 2. Oculta el nodo '$EscudoVisual'.
# 3. Restaura la modulación del personaje a blanco (o dorado si sigue seleccionado).
func desactivar_escudo_phagos() -> void:
	escudo_activo = false
	temporizador_escudo = 0.0

	# Ocultamos el efecto visual del escudo circular:
	if escudo_visual != null:
		escudo_visual.visible = false

	# Restablecemos la apariencia de selección o color natural:
	establecer_seleccionado(esta_seleccionado)
	print("[Heroe] El escudo de absorción de ", nombre_heroe, " ha expirado.")


# ==============================================================================
# FASE 6 - TAREA 2: IMPLEMENTACIÓN DE HABILIDADES INSIGNIA (LYRA Y PHAGOS)
# ==============================================================================

# ==============================================================================
# DISPARO TÁCTICO DE LYRA: ejecutar_habilidad_lyra()
# ==============================================================================
# Qué hace:
# Instancia y dispara un proyectil directo con daño perforante hacia el enemigo más cercano o la orientación de Lyra.
#
# Para qué sirve en el contexto del juego:
# Cumple con la Tarea 2 de la Fase 6: Habilidad insignia de Lyra (disparo táctico de proyectil directo con daño perforante).
# Atraviesa y daña a todos los patógenos alineados en su trayectoria sin detenerse en el primero.
#
# Cómo funciona:
# 1. Determina la dirección de disparo: si hay un enemigo en rango, apunta hacia él; si no, hacia donde mira el sprite.
# 2. Carga e instancia la escena 'res://escenas/ProyectilPerforante.tscn'.
# 3. Añade la instancia al árbol (al contenedor de entidades o al padre del héroe para que se mueva en coordenadas globales).
# 4. Invoca 'disparar(origen, direccion, dano)' pasando la posición global del pivote de arma, vector unitario y daño perforante.
func ejecutar_habilidad_lyra() -> void:
	# 1. Determinamos el vector de orientación para el disparo táctico:
	var direccion_disparo: Vector2 = Vector2.RIGHT
	if sprite_personaje != null and sprite_personaje.flip_h:
		direccion_disparo = Vector2.LEFT

	# 2. Posición de origen del disparo (desde el pivote del arma o posición global del héroe):
	var posicion_disparo: Vector2 = pivote_arma.global_position if pivote_arma != null else (global_position + Vector2(0.0, -25.0))

	# Si tenemos un enemigo fijado como objetivo o escaneado en rango, apuntamos directamente a sus coordenadas:
	if enemigo_objetivo != null and is_instance_valid(enemigo_objetivo) and not enemigo_objetivo.is_queued_for_deletion():
		var centro_enemigo: Vector2 = enemigo_objetivo.global_position
		if enemigo_objetivo.has_node("ColisionCircular"):
			centro_enemigo = enemigo_objetivo.get_node("ColisionCircular").global_position
		elif enemigo_objetivo.has_node("CollisionShape2D"):
			centro_enemigo = enemigo_objetivo.get_node("CollisionShape2D").global_position
		elif not (enemigo_objetivo is Area2D):
			centro_enemigo += Vector2(0.0, -16.0)
		direccion_disparo = posicion_disparo.direction_to(centro_enemigo)

	# 3. Cargar e instanciar la escena del proyectil perforante:
	var escena_proyectil: PackedScene = load("res://escenas/ProyectilPerforante.tscn")
	if escena_proyectil != null:
		var instancia_proyectil: Area2D = escena_proyectil.instantiate() as Area2D
		if instancia_proyectil != null:
			# Añadimos el proyectil al nodo padre del héroe (ej. ContenedorEscuadron o Entidades) para desacoplarlo del movimiento local:
			var padre_destino: Node = get_parent()
			if padre_destino != null:
				padre_destino.add_child(instancia_proyectil)
			else:
				var escena_perf = _obtener_escena_actual()
				if escena_perf != null:
					escena_perf.add_child(instancia_proyectil)

			# Inicializamos la trayectoria y daño perforante del proyectil:
			if instancia_proyectil.has_method("disparar"):
				instancia_proyectil.disparar(posicion_disparo, direccion_disparo, dano_proyectil_lyra)

			print("[Heroe] ¡Lyra ha disparado su Disparo Táctico Perforante hacia: ", direccion_disparo, "!")


# ==============================================================================
# ESCUDO FAGOCÍTICO DE PHAGOS: ejecutar_habilidad_phagos()
# ==============================================================================
# Qué hace:
# Activa un escudo biológico temporal de absorción que reduce en un 60% todo el daño recibido durante 5 segundos.
#
# Para qué sirve en el contexto del juego:
# Cumple con la Tarea 2 de la Fase 6: Habilidad insignia de Phagos (escudo de absorción temporal que reduce el daño recibido).
# Permite que el tanque resista agresiones masivas de hordas de patógenos.
#
# Cómo funciona:
# 1. Establece 'escudo_activo = true' y 'temporizador_escudo = duracion_escudo_phagos'.
# 2. Activa la visibilidad del nodo '$EscudoVisual' (anillo bio-energético protector).
# 3. Aplica un tinte cian/celestial a la modulación del héroe para retroalimentación visual clara.
func ejecutar_habilidad_phagos() -> void:
	escudo_activo = true
	temporizador_escudo = duracion_escudo_phagos

	# Habilitamos la visualización del escudo bio-protector:
	if escudo_visual != null:
		escudo_visual.visible = true

	# Retroalimentación visual: modulación bio-protectora azul/cian brillante:
	modulate = Color(0.6, 1.1, 1.4, 1.0)

	print("[Heroe] ¡Phagos ha activado su Escudo Fagocítico! Reducción: ", int(porcentaje_reduccion_escudo * 100), "% por ", duracion_escudo_phagos, " s.")


# ==============================================================================
# FASE 6 - TAREA 3: ÁREA REGENERATIVA DE AURA: ejecutar_habilidad_aura()
# ==============================================================================
# Qué hace:
# Despliega un campo bio-celular circular de regeneración en la posición del héroe
# que cura a los aliados dentro de su radio durante unos segundos.
#
# Para qué sirve en el contexto del juego:
# Cumple con la Tarea 3 de la Fase 6: Habilidad insignia de Aura.
# Ofrece soporte vital al escuadrón restaurando su salud ante ataques de oleadas patógenas.
#
# Cómo funciona:
# 1. Carga la escena empaquetada 'res://escenas/AreaRegeneracion.tscn'.
# 2. Instancia el nodo y lo añade al contenedor de entidades o padre de los héroes en el mapa.
# 3. Invoca 'configurar_area(origen, duracion, radio, curacion)' pasando la posición actual,
#    tiempo de vida (6 s), radio de acción (110 px) y regeneración por pulso (8 PV).
func ejecutar_habilidad_aura() -> void:
	# Cargar e instanciar la escena del área de regeneración:
	var escena_area: PackedScene = load("res://escenas/AreaRegeneracion.tscn")
	if escena_area != null:
		var instancia_area: Area2D = escena_area.instantiate() as Area2D
		if instancia_area != null:
			# Añadimos el área curativa al contenedor padre o escena global:
			var padre_destino: Node = get_parent()
			if padre_destino != null:
				padre_destino.add_child(instancia_area)
			else:
				var escena_area_dest = _obtener_escena_actual()
				if escena_area_dest != null:
					escena_area_dest.add_child(instancia_area)

			# Configuramos sus parámetros con los valores de Aura:
			if instancia_area.has_method("configurar_area"):
				instancia_area.configurar_area(global_position, duracion_area_aura, radio_area_aura, curacion_por_pulso_aura)

			print("[Heroe] ¡Aura ha desplegado su Área Regenerativa en: ", global_position, "!")


# ==============================================================================
# IDENTIFICADOR DE LYRA: es_lyra() -> bool
# ==============================================================================
# Qué hace: Verifica si esta instancia corresponde a la heroína Lyra.
# Para qué sirve: Modularizar la ejecución de las mecánicas exclusivas de Lyra.
func es_lyra() -> bool:
	return id_heroe == "lyra" or nombre_heroe.to_lower() == "lyra"


# ==============================================================================
# SISTEMA DE ANIMACIÓN Y MUTACIÓN CELULAR DE LYRA
# ==============================================================================

# ==============================================================================
# MUTACIÓN DE MODO DE COMBATE: cambiar_modo_combate(nuevo_modo)
# ==============================================================================
# Qué hace:
# Conmuta el modo de combate activo de Lyra y dispara la animación de mutación orgánica del brazo.
#
# Para qué sirve en el contexto del juego:
# Cumple con el requerimiento: Lyra cuenta con un cuerpo gelatinoso y un brazo orgánico transformable.
# Conmuta dinámicamente entre Ballesta (distancia) y Daga (cuerpo a cuerpo), reflejando visualmente
# la transformación de su mano en la escena.
#
# Cómo funciona:
# 1. Si el nuevo modo es idéntico al actual, retorna sin repetir la animación.
# 2. Actualiza 'modo_combate_actual = nuevo_modo'.
# 3. Altera la visibilidad de los nodos 'ManoBallesta' y 'ManoDaga' bajo 'PivoteArma/BrazoOrganico'.
# 4. Dispara un Tween en Godot 4 que deforma elásticamente la escala del brazo orgánico
#    (squash & stretch celular) y emite un destello de brillo bio-energético.
func cambiar_modo_combate(nuevo_modo: ModoCombate) -> void:
	if modo_combate_actual == nuevo_modo:
		return

	modo_combate_actual = nuevo_modo

	# Sincronizamos la visibilidad de las armas orgánicas:
	if mano_ballesta != null:
		mano_ballesta.visible = (modo_combate_actual == ModoCombate.DISTANCIA_BALLESTA)
	if mano_daga != null:
		mano_daga.visible = (modo_combate_actual == ModoCombate.CUERPO_DAGA)

	# Animación de transformación gelatinosa (squash and stretch bio-celular):
	if brazo_organico != null:
		var animador_mutacion: Tween = create_tween()
		# Fase 1: Aplastamiento horizontal elástico del protoplasma (squash):
		animador_mutacion.tween_property(brazo_organico, "scale", Vector2(1.35, 0.65), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		# Fase 2: Estiramiento compensatorio de masa líquida (stretch):
		animador_mutacion.tween_property(brazo_organico, "scale", Vector2(0.85, 1.25), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		# Fase 3: Retorno a escala natural con elasticidad biológica:
		animador_mutacion.tween_property(brazo_organico, "scale", Vector2(1.0, 1.0), 0.12).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

		# Destello de brillo protoplasmático de mutación:
		var animador_brillo: Tween = create_tween()
		brazo_organico.modulate = Color(1.8, 1.6, 0.5, 1.0)
		animador_brillo.tween_property(brazo_organico, "modulate", Color.WHITE, 0.25)

	var nombre_modo: String = "Ballesta Orgánica" if modo_combate_actual == ModoCombate.DISTANCIA_BALLESTA else "Daga Orgánica"
	print("[Heroe] ¡Lyra transformó su brazo orgánico en: ", nombre_modo, "!")


# ==============================================================================
# ANIMACIÓN DE DISPARO DE BALLESTA: reproducir_animacion_disparo_ballesta()
# ==============================================================================
## Reproducción de animación de caminata base (sobrescrita por cada clase de héroe)
func reproducir_caminata() -> void:
	pass

## Reproducción de animación de reposo base (sobrescrita por cada clase de héroe)
func reproducir_idle() -> void:
	pass

# Qué hace: Genera un efecto cinemático de retroceso (recoil) y tensión en el brazo orgánico.
func reproducir_animacion_disparo_ballesta() -> void:
	if brazo_organico == null:
		return
	var tween_disparo: Tween = create_tween()
	# Retroceso elástico hacia atrás:
	tween_disparo.tween_property(brazo_organico, "position:x", -5.0, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# Retorno rápido a su posición de reposo:
	tween_disparo.tween_property(brazo_organico, "position:x", 0.0, 0.15).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# ==============================================================================
# ANIMACIÓN DE ESTOCADA DE DAGA: reproducir_animacion_ataque_daga()
# ==============================================================================
# Qué hace: Proyecta rápidamente la cuchilla celular hacia adelante simulando una estocada letal.
func reproducir_animacion_ataque_daga() -> void:
	if brazo_organico == null:
		return
	var tween_daga: Tween = create_tween()
	# Extensión punzante hacia el frente:
	tween_daga.tween_property(brazo_organico, "position:x", 12.0, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# Recuperación elástica:
	tween_daga.tween_property(brazo_organico, "position:x", 0.0, 0.14).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


# ==============================================================================
# HABILIDAD ACTIVA: "DESATADA" DE LYRA
# ==============================================================================

# ==============================================================================
# ACTIVACIÓN DE ESTADO DESATADA: ejecutar_habilidad_desatada()
# ==============================================================================
# Qué hace:
# Potencia temporalmente las estadísticas de Lyra y modifica sus pasivas de ataque:
# - Aumenta su daño ofensivo (+50%).
# - Aumenta su cadencia/velocidad de ataque (reduciendo en un 40% el tiempo de espera).
# - Aumenta su velocidad de desplazamiento (+40%).
# - Modifica pasivas: mientras "Desatada" esté activa, TODOS sus ataques (ballesta y daga) aplican veneno.
#
# Cómo funciona:
# 1. Almacena los valores base actuales.
# 2. Multiplica daño, velocidad de movimiento y velocidad de ataque.
# 3. Activa 'desatada_activa = true' e inicia 'temporizador_desatada = duracion_desatada'.
# 4. Modula el color de Lyra con un aura carmesí/magenta bio-letal vibrante.
func ejecutar_habilidad_desatada() -> void:
	desatada_activa = true
	temporizador_desatada = duracion_desatada

	# Aplicamos los multiplicadores estadísticos temporales:
	poder_ataque = poder_ataque_base * multiplicador_dano_desatada
	tiempo_entre_ataques = tiempo_ataques_base * multiplicador_cadencia_desatada
	velocidad_movimiento = velocidad_movimiento_base * multiplicador_velocidad_desatada

	# Retroalimentación visual: resplandor violento magenta/carmesí de frenesí celular:
	modulate = Color(1.6, 0.5, 1.3, 1.0)

	print("[Heroe] ¡Lyra ha entrado en estado DESATADA! Daño: ", poder_ataque, ", Cadencia: ", tiempo_entre_ataques, "s, Vel: ", velocidad_movimiento, ". ¡TODOS sus ataques aplican veneno durante ", duracion_desatada, " s!")


# ==============================================================================
# FINALIZACIÓN DE DESATADA: desactivar_desatada()
# ==============================================================================
# Qué hace: Restablece fielmente los atributos y apariencia de Lyra tras vencer el temporizador.
func desactivar_desatada() -> void:
	desatada_activa = false
	temporizador_desatada = 0.0

	# Restauración matemática a los valores base predeterminados:
	poder_ataque = poder_ataque_base
	tiempo_entre_ataques = tiempo_ataques_base
	velocidad_movimiento = velocidad_movimiento_base

	# Restauramos la modulación cromática estándar:
	establecer_seleccionado(esta_seleccionado)
	print("[Heroe] El estado Desatada de Lyra ha expirado. Estadísticas normalizadas.")


# ==============================================================================
# PROCESAMIENTO DE DESATADA: procesar_duracion_desatada(delta)
# ==============================================================================
# Qué hace: Descuenta el tiempo restante de Desatada en cada fotograma físico.
func procesar_duracion_desatada(delta: float) -> void:
	if desatada_activa:
		temporizador_desatada -= delta
		if temporizador_desatada <= 0.0:
			desactivar_desatada()


# ==============================================================================
# PASIVA DE SUPERVIVENCIA: ESCUDO SALVAVIDAS ANTE GOLPE LETAL
# ==============================================================================

# ==============================================================================
# ACTIVACIÓN DE SUPERVIVENCIA: activar_escudo_supervivencia()
# ==============================================================================
# Qué hace:
# Salva a Lyra ante un golpe letal que la fuera a destruir:
# - Fija instantáneamente su salud en 1 punto de vida.
# - Activa un escudo bio-celular protector que la vuelve completamente inmune al daño por 3 segundos.
# - Inicia el enfriamiento de la pasiva de supervivencia.
func activar_escudo_supervivencia() -> void:
	# Dejamos a Lyra exactamente con 1 punto de vida:
	vida_actual = 1.0

	# Activamos la ventana de inmunidad total:
	es_inmune_al_dano = true
	temporizador_inmunidad = duracion_inmunidad_supervivencia
	if GestorGlobal != null and GestorGlobal.has_method("iniciar_sfx_escudo_lyra"):
		GestorGlobal.iniciar_sfx_escudo_lyra()

	# Consumimos la disponibilidad de la pasiva y arrancamos su recarga:
	pasiva_supervivencia_disponible = false
	temporizador_recarga_supervivencia = tiempo_recarga_supervivencia

	# Encendemos la visualización del escudo bio-protector morado con rayos:
	_inicializar_escudo_visual()
	if modo_escudo_supervivencia == "pixel_art" and nodo_escudo_pixel_lyra != null:
		nodo_escudo_pixel_lyra.visible = true
		nodo_escudo_pixel_lyra.play("default")
		if nodo_escudo_supervivencia_lyra != null:
			nodo_escudo_supervivencia_lyra.visible = false
	elif nodo_escudo_supervivencia_lyra != null:
		nodo_escudo_supervivencia_lyra.visible = true
		if nodo_escudo_pixel_lyra != null:
			nodo_escudo_pixel_lyra.visible = false
	elif escudo_visual != null:
		escudo_visual.visible = true
		escudo_visual.width = 0.0
		escudo_visual.default_color = Color(0.0, 0.0, 0.0, 0.0)
		var relleno: Polygon2D = escudo_visual.get_node_or_null("RellenoEscudo") as Polygon2D
		if relleno != null:
			if material_escudo_supervivencia_lyra != null:
				relleno.material = material_escudo_supervivencia_lyra
			else:
				relleno.color = Color(0.65, 0.25, 0.95, 0.45)

	# Modulación áurea/violácea de emergencia celular:
	modulate = Color(1.4, 0.9, 1.8, 1.0)

	# Texto flotante distintivo
	var escena_raiz = _obtener_escena_actual()
	if escena_raiz != null:
		var script_num = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
		if script_num != null and script_num.has_method("crear_texto"):
			script_num.crear_texto(escena_raiz, global_position + Vector2(0.0, -32.0), "¡SUPERVIVENCIA CELULAR!", Color(1.4, 0.5, 1.8), 12)

	# Refrescamos de inmediato la interfaz de vida en pantalla:
	actualizar_interfaz_visual()

	print("[Heroe] ¡PASIVA DE SUPERVIVENCIA ACTIVADA! Lyra resistió un golpe fatal, queda con 1 PV y es inmune al daño por ", duracion_inmunidad_supervivencia, " s!")


# ==============================================================================
# PROCESAMIENTO DE SUPERVIVENCIA: procesar_pasiva_supervivencia(delta)
# ==============================================================================
# Qué hace: Controla la expiración de la inmunidad temporal y la recarga de la pasiva.
func procesar_pasiva_supervivencia(delta: float) -> void:
	# 1. Descuento de la ventana de inmunidad activa:
	if es_inmune_al_dano:
		temporizador_inmunidad -= delta
		if temporizador_inmunidad <= 0.0:
			es_inmune_al_dano = false
			temporizador_inmunidad = 0.0
			if GestorGlobal != null and GestorGlobal.has_method("detener_sfx_escudo_lyra"):
				GestorGlobal.detener_sfx_escudo_lyra(true)
			if nodo_escudo_supervivencia_lyra != null:
				nodo_escudo_supervivencia_lyra.visible = false
			if nodo_escudo_pixel_lyra != null:
				nodo_escudo_pixel_lyra.visible = false
				nodo_escudo_pixel_lyra.stop()
			if not escudo_activo and escudo_visual != null:
				escudo_visual.visible = false
				var relleno: Polygon2D = escudo_visual.get_node_or_null("RellenoEscudo") as Polygon2D
				if relleno != null:
					relleno.material = null
					relleno.color = Color(0.22, 0.72, 1.0, 0.32)
			establecer_seleccionado(esta_seleccionado)
			print("[Heroe] La inmunidad de supervivencia de Lyra ha finalizado.")

	# 2. Descuento de la recarga de la pasiva:
	if not pasiva_supervivencia_disponible:
		temporizador_recarga_supervivencia -= delta
		if temporizador_recarga_supervivencia <= 0.0:
			temporizador_recarga_supervivencia = 0.0
			pasiva_supervivencia_disponible = true
			print("[Heroe] ¡La pasiva de supervivencia celular de Lyra está lista nuevamente!")


# ==============================================================================
# FUNCIÓN VIRTUAL DE EFECTO: ejecutar_efecto_habilidad()
# ==============================================================================
# Qué hace:
# Enruta la ejecución de la habilidad correspondiente según el identificador único 'id_heroe' o 'nombre_heroe'.
#
# Para qué sirve en el contexto del juego:
# Despachar polimórficamente la habilidad "Desatada" de Lyra, el "Escudo Fagocítico" de Phagos
# o el "Área Regenerativa" de Aura.
func ejecutar_efecto_habilidad() -> void:
	# Enrutamiento según el héroe que ejecuta la acción:
	if id_heroe == "lyra" or nombre_heroe == "Lyra":
		ejecutar_habilidad_desatada()
	elif id_heroe == "macrofago" or id_heroe == "phagos" or nombre_heroe == "Phagos" or nombre_heroe == "Titán Fagocito":
		ejecutar_habilidad_phagos()
	elif id_heroe == "dendritica" or id_heroe == "aura" or nombre_heroe == "Aura" or nombre_heroe == "Centinela Dendrítica":
		ejecutar_habilidad_aura()
	else:
		print("[Heroe] ", nombre_heroe, " ha ejecutado su habilidad base: ", nombre_habilidad)


# ==============================================================================
# SISTEMA DE EQUIPAMIENTO Y PASIVAS CELULARES (FASE 10)
# ==============================================================================

# Variables de almacenamiento de bonificaciones de equipamiento:
var bono_mitigacion_equipamiento: float = 0.0
var bono_robo_vida_equipamiento: float = 0.0
var bono_velocidad_ataque_equipamiento: float = 0.0
var bono_reflejo_equipamiento: float = 0.0
var bono_regeneracion_vida: float = 0.0
var bono_escudo_inicial: float = 0.0
var bono_prob_critico: float = 0.0
var bono_velocidad_movimiento_extra: float = 0.0
var bono_penetracion_defensa: float = 0.0
var bono_cadencia_rango: float = 0.0
var bono_aura_curacion: float = 0.0
var bono_prob_veneno: float = 0.0
var bono_espina_onda: float = 0.0
var bono_impacto_balistico: float = 0.0
var bono_brote_critico: float = 0.0
var bono_dano_critico_extra: float = 0.0
var bono_domo_anti_muerte: float = 0.0
var bono_rayo_plasma: float = 0.0
var bono_burbuja_salvavidas: float = 0.0
var bono_prob_invisibilidad_matar: float = 0.0
var bono_defensa_extra: float = 0.0
var bono_dano_por_vida_max: float = 0.0
var bono_regen_pulso_por_defensa: float = 0.0
var bono_escudo_duracion_cd_vel: float = 0.0
var bono_sifon_estados_al_matar: float = 0.0
var bono_reducir_cd_hab1_con_hab2: float = 0.0
var bono_overdrive_con_escudo: float = 0.0

var _bono_atk_corazon_carmesi: float = 0.0
var _bono_atk_overdrive_escudo: float = 0.0
var _overdrive_escudo_activo: bool = false
var _cd_pulso_coraza_queratina: float = 0.0

# Estado de Domo Anti-Muerte (Bastión Fagocítico Alfa - Tanque)
var domo_anti_muerte_disponible: bool = true
var domo_anti_muerte_activo: bool = false
var inmunidad_santuario_activa: bool = false
var temporizador_domo_anti_muerte: float = 0.0
var cooldown_domo_anti_muerte: float = 0.0

# Estado de Invisibilidad Celular (Rol Asesino - Aguijón Quimera Letal)
var esta_invisible: bool = false
var temporizador_invisibilidad: float = 0.0
var _tween_invisibilidad: Tween = null

# Estado de Burbuja Salvavidas Esmeralda (Flor de Regeneración Primaria - Sanador)
var burbuja_salvavidas_activa: bool = false
var puntos_escudo_burbuja: float = 0.0
var temporizador_duracion_burbuja: float = 0.0
var temporizador_recarga_burbuja: float = 0.0
var nodo_burbuja_esmeralda_visual: Node2D = null

var temporizador_aura_curacion: float = 0.0
var ultimo_atacante: Node2D = null

var porcentaje_mitigacion: float:
	get:
		return bono_mitigacion_equipamiento
	set(valor):
		bono_mitigacion_equipamiento = valor

var porcentaje_robo_vida: float:
	get:
		return bono_robo_vida_equipamiento
	set(valor):
		bono_robo_vida_equipamiento = valor

var velocidad_ataque_multiplicador: float:
	get:
		return 1.0 + (bono_velocidad_ataque_equipamiento / 100.0)
	set(valor):
		# Convierte un multiplicador (ej. 1.20) en bono porcentual (+20%):
		bono_velocidad_ataque_equipamiento = (valor - 1.0) * 100.0
		if tiempo_ataques_base > 0.0 and valor > 0.0:
			tiempo_entre_ataques = max(0.2, tiempo_ataques_base / valor)

var porcentaje_reflejo: float:
	get:
		return bono_reflejo_equipamiento
	set(valor):
		bono_reflejo_equipamiento = valor

# Función para consultar y aplicar bonificaciones de las 3 ranuras del héroe.
# Qué hace: Consulta al Singleton GlobalInventory las bonificaciones agregadas de artefactos.
# Para qué sirve: Elevar la vida máxima, acelerar cadencia y registrar mitigación / robo de vida.
# Cómo funciona: Invoca GlobalInventory.calcular_bonificaciones_heroe(id_heroe) y ajusta atributos.
func aplicar_bonificaciones_equipamiento() -> void:
	var inventario_global: Node = null
	if Engine.has_singleton("GlobalInventory"):
		inventario_global = Engine.get_singleton("GlobalInventory")
	elif is_inside_tree():
		inventario_global = get_node_or_null("/root/GlobalInventory")
		if inventario_global == null and get_tree() != null and get_tree().root != null:
			inventario_global = get_tree().root.get_node_or_null("GlobalInventory")
	
	if inventario_global == null:
		# Búsqueda en el padre o ancestros si aún no se ha integrado al árbol principal:
		var actual: Node = get_parent()
		while actual != null:
			if actual.name == "GlobalInventory":
				inventario_global = actual
				break
			var hijo_inv = actual.find_child("GlobalInventory", true, false)
			if hijo_inv != null:
				inventario_global = hijo_inv
				break
			actual = actual.get_parent()

	if inventario_global == null:
		print("[Heroe] No se pudo encontrar GlobalInventory para aplicar bonificaciones a ", nombre_heroe)
		return

	# Consultamos bonificaciones usando id_heroe o nombre_heroe para máxima compatibilidad:
	var id_consulta: String = id_heroe if not id_heroe.is_empty() else nombre_heroe
	var bonos: Dictionary = inventario_global.calcular_bonificaciones_heroe(id_consulta)
	
	# 1. Bono de Vida Máxima:
	var vida_extra: float = float(bonos.get("vida_maxima_extra", 0.0))
	vida_maxima += vida_extra
	
	# 2. Bonos porcentuales:
	bono_mitigacion_equipamiento = float(bonos.get("porcentaje_mitigacion", 0.0))
	bono_robo_vida_equipamiento = float(bonos.get("porcentaje_robo_vida", 0.0))
	bono_velocidad_ataque_equipamiento = float(bonos.get("porcentaje_velocidad_ataque", 0.0))
	bono_reflejo_equipamiento = float(bonos.get("porcentaje_reflejo_dano", 0.0))

	# Nuevas estadísticas derivadas de los 22 artefactos únicos:
	bono_regeneracion_vida = float(bonos.get("regeneracion_vida", 0.0))
	bono_escudo_inicial = float(bonos.get("escudo_inicial", 0.0))
	bono_prob_critico = float(bonos.get("prob_critico", 0.0))
	bono_velocidad_movimiento_extra = float(bonos.get("velocidad_movimiento", 0.0))
	bono_penetracion_defensa = float(bonos.get("penetracion_defensa", 0.0))
	bono_cadencia_rango = float(bonos.get("cadencia_rango", 0.0))
	bono_aura_curacion = float(bonos.get("aura_curacion", 0.0))
	bono_prob_veneno = float(bonos.get("prob_veneno", 0.0))
	bono_espina_onda = float(bonos.get("espina_onda", 0.0))
	bono_impacto_balistico = float(bonos.get("impacto_balistico", 0.0))
	bono_brote_critico = float(bonos.get("brote_critico", 0.0))
	bono_dano_critico_extra = float(bonos.get("dano_critico", 0.0))
	bono_domo_anti_muerte = float(bonos.get("domo_anti_muerte", 0.0))
	bono_rayo_plasma = float(bonos.get("rayo_plasma", 0.0))
	bono_burbuja_salvavidas = float(bonos.get("burbuja_salvavidas", 0.0))
	bono_prob_invisibilidad_matar = float(bonos.get("prob_invisibilidad_matar", 0.0))
	bono_defensa_extra = float(bonos.get("defensa_extra", 0.0))
	bono_dano_por_vida_max = float(bonos.get("dano_por_vida_max", 0.0))
	bono_regen_pulso_por_defensa = float(bonos.get("regen_pulso_por_defensa", 0.0))
	bono_escudo_duracion_cd_vel = float(bonos.get("escudo_duracion_cd_vel", 0.0))
	bono_sifon_estados_al_matar = float(bonos.get("sifon_estados_al_matar", 0.0))
	bono_reducir_cd_hab1_con_hab2 = float(bonos.get("reducir_cd_hab1_con_hab2", 0.0))
	bono_overdrive_con_escudo = float(bonos.get("overdrive_con_escudo", 0.0))

	if bono_defensa_extra > 0.0:
		defensa += bono_defensa_extra

	# Aplicar velocidad de movimiento extra:
	if bono_velocidad_movimiento_extra > 0.0:
		velocidad_movimiento *= (1.0 + (bono_velocidad_movimiento_extra / 100.0))

	# Aplicar escudo inicial si existe:
	if bono_escudo_inicial > 0.0:
		vida_actual = min(vida_maxima, vida_actual + bono_escudo_inicial)

	# 3. Ajuste de cadencia de ataque según velocidad de ataque y cadencia de rango:
	var total_vel_ataque: float = bono_velocidad_ataque_equipamiento
	if alcance_distancia > 0.0 and bono_cadencia_rango > 0.0:
		total_vel_ataque += bono_cadencia_rango
	if total_vel_ataque > 0.0:
		var factor_cadencia: float = 1.0 + (total_vel_ataque / 100.0)
		tiempo_entre_ataques = max(0.2, tiempo_entre_ataques / factor_cadencia)

	# 4. Ajuste de rango de ataque extra:
	var rango_extra: float = float(bonos.get("rango_extra", 0.0))
	if rango_extra > 0.0:
		if alcance_distancia > 0.0:
			alcance_distancia += rango_extra
		alcance_cuerpo_a_cuerpo += (rango_extra * 0.4)

	# Ajuste de daño por impacto balístico:
	if bono_impacto_balistico > 0.0:
		poder_ataque *= (1.0 + (bono_impacto_balistico / 100.0))

	print("[Heroe] Bonificaciones de equipamiento aplicadas a %s (%s): Vida +%d, Mitigación +%.1f%%, Robo Vida +%.1f%%, Invisibilidad +%.1f%%" % [
		nombre_heroe,
		id_consulta,
		int(vida_extra),
		bono_mitigacion_equipamiento,
		bono_robo_vida_equipamiento,
		bono_prob_invisibilidad_matar
	])


# Función para aplicar Robo de Vida tras un ataque físico exitoso.
# Qué hace: Recupera una fracción porcentual del daño infligido.
# Para qué sirve: Cumplir con el efecto pasivo ROBO_DE_VIDA de artefactos (ej. Filo Vampírico).
# Cómo funciona: Calcula la curación = dano_asestado * (porcentaje / 100) y suma a vida_actual.
func aplicar_robo_de_vida(dano_asestado: float) -> void:
	if bono_robo_vida_equipamiento <= 0.0:
		return

	if vida_actual >= vida_maxima:
		print("[Heroe RoboVida] %s tiene salud completa (%.1f/%.1f). Bono activo: %.1f%%" % [
			nombre_heroe, vida_actual, vida_maxima, bono_robo_vida_equipamiento
		])
		return

	var curacion: float = dano_asestado * (bono_robo_vida_equipamiento / 100.0)
	var vida_previa: float = vida_actual
	vida_actual = min(vida_maxima, vida_actual + curacion)
	actualizar_interfaz_visual()
	print("[Heroe RoboVida] ¡ÉXITO! %s aplicó Robo de Vida (%.1f%% sobre %.1f daño): +%.2f PV (Salud: %.1f -> %.1f / %.1f)" % [
		nombre_heroe,
		bono_robo_vida_equipamiento,
		dano_asestado,
		curacion,
		vida_previa,
		vida_actual,
		vida_maxima
	])


# ==============================================================================
# ESCALADO DE ESTADÍSTICAS POR PROGRESIÓN DE NIVEL (NIVELES 1 A 10)
# ==============================================================================

## Lee el nivel y las estadísticas escaladas desde GestorGlobal
func aplicar_progresion_de_nivel() -> void:
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor == null:
		return

	var id_consulta: String = id_heroe
	if id_consulta == "phagos":
		id_consulta = "macrofago"
	elif id_consulta == "aura":
		id_consulta = "dendritica"

	if gestor.has_method("obtener_estadisticas_escaladas"):
		var stats: Dictionary = gestor.obtener_estadisticas_escaladas(id_consulta)
		nivel = clampi(int(stats.get("nivel", 1)), 1, 10)
		vida_maxima = float(stats.get("vida_maxima", vida_maxima))
		if id_consulta == "lyra" and "bono_hp_cosecha_desatada" in gestor:
			var bono_cosecha: float = float(gestor.bono_hp_cosecha_desatada)
			if bono_cosecha > 0.0:
				vida_maxima += bono_cosecha
		poder_ataque = float(stats.get("ataque", poder_ataque))
		defensa = float(stats.get("defensa", defensa))
		if id_consulta == "macrofago" and "bono_defensa_fagocitosis_adaptativa" in gestor:
			var bono_fago: float = float(gestor.bono_defensa_fagocitosis_adaptativa)
			if bono_fago > 0.0:
				defensa += bono_fago

		var cadencia_mult: float = float(stats.get("multiplicador_tiempo_ataque", 1.0))
		tiempo_entre_ataques *= cadencia_mult

		poder_ataque_base = poder_ataque
		tiempo_ataques_base = tiempo_entre_ataques

		print("[Heroe] Progresión aplicada a %s: Nivel %d | HP Max: %.1f | Atq: %.1f | Def: %.1f | Cadencia: %.2fs" % [
			nombre_heroe, nivel, vida_maxima, poder_ataque, defensa, tiempo_entre_ataques
		])


# ==============================================================================
# MECÁNICAS DE ARTEFACTOS BIOLÓGICOS Y EFECTO DE INVISIBILIDAD (ROL ASESINO)
# ==============================================================================

## Notificación recibida cuando este héroe elimina a un patógeno enemigo
func notificar_enemigo_eliminado(_enemigo: Node) -> void:
	# Verificamos si tiene probabilidad de invisibilidad al matar (Item Legendario Asesino: Aguijón Quimera Letal)
	if bono_prob_invisibilidad_matar > 0.0:
		# Comprobamos que el héroe porte el rol ASESINO
		var roles_heroe: Array = []
		var inv_global = get_node_or_null("/root/GlobalInventory")
		if inv_global != null and inv_global.has_method("obtener_roles_de_heroe"):
			roles_heroe = inv_global.obtener_roles_de_heroe(id_heroe)

		var es_asesino: bool = false
		for r in roles_heroe:
			if int(r) == int(Item.RolCelular.ASESINO):
				es_asesino = true
				break

		if es_asesino:
			var tirada: float = randf() * 100.0
			if tirada <= bono_prob_invisibilidad_matar:
				activar_invisibilidad(2.0)


## Activa el estado de camuflaje biológico/invisibilidad durante un tiempo estipulado
func activar_invisibilidad(duracion: float = 2.0) -> void:
	esta_invisible = true
	temporizador_invisibilidad = duracion

	if _tween_invisibilidad and _tween_invisibilidad.is_valid():
		_tween_invisibilidad.kill()

	# Modulación visual: translucidez moderada y perfectamente legible (50% de opacidad)
	# Permite al jugador seguir a su héroe con total claridad mientras transmite el camuflaje.
	_tween_invisibilidad = create_tween()
	_tween_invisibilidad.set_parallel(true)
	_tween_invisibilidad.tween_property(self, "modulate", Color(0.85, 1.05, 1.25, 0.50), 0.15)
	
	var nodo_vis = get_node_or_null("Visual")
	if nodo_vis != null:
		_tween_invisibilidad.tween_property(nodo_vis, "modulate:a", 0.50, 0.15)

	# Si es Lyra con shader de aura (modo Desatada), atenuar también la intensidad del shader
	var sprite_vis = get_node_or_null("Visual/Sprite2D") as Sprite2D
	if sprite_vis != null and sprite_vis.material is ShaderMaterial:
		var mat = sprite_vis.material as ShaderMaterial
		if mat.get_shader_parameter("multiplicador_brillo") != null:
			mat.set_shader_parameter("multiplicador_brillo", 0.5)

	# Número flotante distintivo
	var escena_raiz = _obtener_escena_actual()
	if escena_raiz != null:
		var script_num = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
		if script_num != null and script_num.has_method("crear_texto"):
			script_num.crear_texto(escena_raiz, global_position + Vector2(0.0, -32.0), "👻 ¡CAMUFLAJE INVISIBLE!", Color(0.5, 1.6, 2.0), 12)

	print("[Heroe Asesino] ¡%s se ha vuelto INVISIBLE durante %.1f segundos! (Sin interrumpir acciones)" % [nombre_heroe, duracion])


## Restaura la visibilidad normal del héroe
func desactivar_invisibilidad() -> void:
	esta_invisible = false
	temporizador_invisibilidad = 0.0

	if _tween_invisibilidad and _tween_invisibilidad.is_valid():
		_tween_invisibilidad.kill()

	_tween_invisibilidad = create_tween()
	_tween_invisibilidad.set_parallel(true)
	var col_destino = Color(1.25, 1.25, 0.7, 1.0) if esta_seleccionado else Color.WHITE
	_tween_invisibilidad.tween_property(self, "modulate", col_destino, 0.25)
	
	var nodo_vis = get_node_or_null("Visual")
	if nodo_vis != null:
		_tween_invisibilidad.tween_property(nodo_vis, "modulate:a", 1.0, 0.25)

	var sprite_vis = get_node_or_null("Visual/Sprite2D") as Sprite2D
	if sprite_vis != null and sprite_vis.material is ShaderMaterial:
		var mat = sprite_vis.material as ShaderMaterial
		if mat.get_shader_parameter("multiplicador_brillo") != null:
			mat.set_shader_parameter("multiplicador_brillo", 1.35)

	print("[Heroe Asesino] %s ha vuelto a ser visible." % nombre_heroe)


## Activa el Domo de Invulnerabilidad temporal del Bastión Fagocítico Alfa
func activar_domo_anti_muerte(duracion: float) -> void:
	vida_actual = max(1.0, vida_maxima * 0.15) # Recupera 15% de vida de emergencia
	domo_anti_muerte_activo = true
	domo_anti_muerte_disponible = false
	temporizador_domo_anti_muerte = duracion
	cooldown_domo_anti_muerte = 45.0 # 45 segundos de recarga

	_inicializar_escudo_visual()
	if escudo_visual != null:
		escudo_visual.visible = true
		escudo_visual.modulate = Color(1.5, 1.2, 0.3, 1.0) # Dorado / ámbar reluciente de bastión
		escudo_visual.scale = Vector2(1.2, 1.2)
		var relleno: Polygon2D = escudo_visual.get_node_or_null("RellenoEscudo") as Polygon2D
		if relleno != null:
			relleno.color = Color(1.0, 0.8, 0.2, 0.45)

	# Número flotante distintivo
	var escena_raiz = _obtener_escena_actual()
	if escena_raiz != null:
		var script_num = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
		if script_num != null and script_num.has_method("crear_texto"):
			script_num.crear_texto(escena_raiz, global_position + Vector2(0.0, -34.0), "¡BASTIÓN DEFENSIVO ACTIVADO!", Color(1.8, 1.4, 0.2), 12)

	actualizar_interfaz_visual()
	print("[Heroe Tanque] ¡BASTIÓN FAGOCÍTICO ACTIVADO! %s resistió la muerte y despliega un domo por %.1fs!" % [nombre_heroe, duracion])


## Desactiva el Domo de Invulnerabilidad del Bastión Fagocítico
func desactivar_domo_anti_muerte() -> void:
	domo_anti_muerte_activo = false
	inmunidad_santuario_activa = false
	temporizador_domo_anti_muerte = 0.0
	if not escudo_activo and not tiene_escudo_emergencia and escudo_visual != null:
		escudo_visual.visible = false
		escudo_visual.scale = Vector2.ONE
		escudo_visual.modulate = Color.WHITE
		var relleno: Polygon2D = escudo_visual.get_node_or_null("RellenoEscudo") as Polygon2D
		if relleno != null:
			relleno.material = null
			relleno.color = Color(0.22, 0.72, 1.0, 0.32)
	print("[Heroe Tanque] El domo del Bastión Fagocítico de %s ha finalizado." % nombre_heroe)


## Inicializa el nodo visual de la Burbuja Esmeralda (Flor de Regeneración Primaria)
func _asegurar_nodo_burbuja_esmeralda() -> void:
	if nodo_burbuja_esmeralda_visual != null and is_instance_valid(nodo_burbuja_esmeralda_visual):
		return

	nodo_burbuja_esmeralda_visual = Node2D.new()
	nodo_burbuja_esmeralda_visual.name = "BurbujaEsmeraldaVisual"
	nodo_burbuja_esmeralda_visual.position = Vector2(0.0, -20.0)
	nodo_burbuja_esmeralda_visual.z_index = 3
	nodo_burbuja_esmeralda_visual.visible = false

	var radio: float = 35.0
	var segmentos: int = 36
	var puntos: PackedVector2Array = PackedVector2Array()
	for i in range(segmentos + 1):
		var ang: float = float(i) * (TAU / float(segmentos))
		puntos.append(Vector2(cos(ang) * radio, sin(ang) * radio))

	# Relleno verde esmeralda translúcido
	var poligono: Polygon2D = Polygon2D.new()
	poligono.polygon = puntos
	poligono.color = Color(0.05, 0.95, 0.45, 0.28) # Verde esmeralda bioluminiscente translúcido
	nodo_burbuja_esmeralda_visual.add_child(poligono)

	# Borde esmeralda brillante distintivo
	var contorno: Line2D = Line2D.new()
	contorno.points = puntos
	contorno.width = 2.4
	contorno.default_color = Color(0.2, 1.8, 0.7, 0.85)
	nodo_burbuja_esmeralda_visual.add_child(contorno)

	add_child(nodo_burbuja_esmeralda_visual)


## Activa la Burbuja Esmeralda Salvavidas (Flor de Regeneración Primaria)
func activar_burbuja_salvavidas() -> void:
	burbuja_salvavidas_activa = true
	temporizador_duracion_burbuja = 6.0 # Dura 6 segundos
	temporizador_recarga_burbuja = 10.0 # Se recarga cada 10 segundos
	puntos_escudo_burbuja = vida_maxima * (bono_burbuja_salvavidas / 100.0)

	_asegurar_nodo_burbuja_esmeralda()
	if nodo_burbuja_esmeralda_visual != null:
		nodo_burbuja_esmeralda_visual.visible = true
		nodo_burbuja_esmeralda_visual.modulate.a = 1.0

	var escena_raiz = _obtener_escena_actual()
	if escena_raiz != null:
		var script_num = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
		if script_num != null and script_num.has_method("crear_texto"):
			script_num.crear_texto(escena_raiz, global_position + Vector2(0.0, -34.0), "🌿 ¡BURBUJA ESMERALDA!", Color(0.2, 1.8, 0.7), 12)

	print("[Heroe Sanador] ¡BURBUJA ESMERALDA ACTIVADA en %s! Absorbe hasta %.1f de daño por 6s." % [nombre_heroe, puntos_escudo_burbuja])


## Desactiva y disipa la Burbuja Esmeralda
func desactivar_burbuja_salvavidas() -> void:
	burbuja_salvavidas_activa = false
	puntos_escudo_burbuja = 0.0
	temporizador_duracion_burbuja = 0.0
	if nodo_burbuja_esmeralda_visual != null:
		var tw = nodo_burbuja_esmeralda_visual.create_tween()
		tw.tween_property(nodo_burbuja_esmeralda_visual, "modulate:a", 0.0, 0.25)
		tw.tween_callback(func():
			if nodo_burbuja_esmeralda_visual != null:
				nodo_burbuja_esmeralda_visual.visible = false
		)
	print("[Heroe Sanador] La Burbuja Esmeralda de %s se ha disipado." % nombre_heroe)


## Procesa los ciclos temporales de efectos pasivos en _physics_process
func procesar_efectos_pasivos_equipamiento(delta: float) -> void:
	# 0. Temporizador y recarga de Domo Anti-Muerte (Bastión Fagocítico)
	if domo_anti_muerte_activo:
		temporizador_domo_anti_muerte -= delta
		if temporizador_domo_anti_muerte <= 0.0:
			desactivar_domo_anti_muerte()
		else:
			if escudo_visual != null and escudo_visual.visible:
				var t_msec = Time.get_ticks_msec()
				var pulso_domo = 1.15 + sin(t_msec * 0.01) * 0.08
				escudo_visual.scale = Vector2(pulso_domo, pulso_domo)

	if not domo_anti_muerte_disponible:
		cooldown_domo_anti_muerte -= delta
		if cooldown_domo_anti_muerte <= 0.0:
			domo_anti_muerte_disponible = true
			cooldown_domo_anti_muerte = 0.0
			print("[Heroe Tanque] Bastión Fagocítico Alfa recargado y listo.")

	# 1. Temporizador de Invisibilidad
	if esta_invisible:
		temporizador_invisibilidad -= delta
		if temporizador_invisibilidad <= 0.0:
			desactivar_invisibilidad()

	# 2. Regeneración de salud continua por segundo (Ribosoma Sintético)
	if bono_regeneracion_vida > 0.0 and vida_actual > 0.0 and vida_actual < vida_maxima:
		vida_actual = min(vida_maxima, vida_actual + (bono_regeneracion_vida * delta))
		actualizar_interfaz_visual()

	# 3. Brote Vital Crítico (<30% HP - Vesícula Fagocítica Vital)
	if bono_brote_critico > 0.0 and vida_actual > 0.0 and (vida_actual / vida_maxima) <= 0.30:
		vida_actual = min(vida_maxima, vida_actual + (bono_brote_critico * delta))
		actualizar_interfaz_visual()

	# 4. Aura de Curación Periódica cada 5s (Glándula Sérica Regenerativa)
	if bono_aura_curacion > 0.0 and vida_actual > 0.0:
		temporizador_aura_curacion += delta
		if temporizador_aura_curacion >= 5.0:
			temporizador_aura_curacion = 0.0
			_emitir_pulso_aura_curacion(bono_aura_curacion)

	# 5. Burbuja Celular Esmeralda cada 10s con 6s de duración (Flor de Regeneración Primaria)
	if bono_burbuja_salvavidas > 0.0 and vida_actual > 0.0:
		if burbuja_salvavidas_activa:
			temporizador_duracion_burbuja -= delta
			if temporizador_duracion_burbuja <= 0.0 or puntos_escudo_burbuja <= 0.0:
				desactivar_burbuja_salvavidas()
			else:
				if nodo_burbuja_esmeralda_visual != null and nodo_burbuja_esmeralda_visual.visible:
					var tm = Time.get_ticks_msec()
					var pulso = 1.0 + sin(tm * 0.007) * 0.05
					nodo_burbuja_esmeralda_visual.scale = Vector2(pulso, pulso)
		else:
			temporizador_recarga_burbuja -= delta
			if temporizador_recarga_burbuja <= 0.0:
				activar_burbuja_salvavidas()

	# 6. Efectos dinámicos de Reliquias de Héroe y nuevos Legendarios Universales
	_actualizar_bonos_dinamicos_reliquias(delta)


func tiene_algun_escudo_activo() -> bool:
	return escudo_activo or tiene_escudo_emergencia or escudo_santuario_vital_activo or burbuja_salvavidas_activa


func aplicar_reloj_mitosis_hab2() -> void:
	if bono_reducir_cd_hab1_con_hab2 <= 0.0:
		return
	if tiempo_recarga_actual > 0.0:
		var red: float = tiempo_recarga_actual * clampf(bono_reducir_cd_hab1_con_hab2 / 100.0, 0.05, 0.60)
		tiempo_recarga_actual = maxf(0.0, tiempo_recarga_actual - red)
		if tiempo_recarga_actual <= 0.0:
			habilidad_lista = true


func _emitir_pulso_coraza_queratina() -> void:
	if not is_inside_tree():
		return
	_cd_pulso_coraza_queratina = 0.45
	var dano_pulso: float = maxf(4.0, defensa * (bono_regen_pulso_por_defensa / 100.0) * 5.0)
	var radio_pulso: float = 115.0
	var escena_raiz = _obtener_escena_actual()
	if escena_raiz != null:
		var onda := Line2D.new()
		onda.width = 4.0
		onda.closed = true
		onda.default_color = Color(1.0, 0.22, 0.58, 0.90)
		var pts := PackedVector2Array()
		for i in range(20):
			var a := float(i) * TAU / 20.0
			pts.append(Vector2(cos(a) * 14.0, sin(a) * 14.0))
		onda.points = pts
		onda.global_position = global_position
		onda.z_index = 14
		escena_raiz.add_child(onda)
		var tw := onda.create_tween().set_parallel(true)
		tw.tween_property(onda, "scale", Vector2(radio_pulso / 14.0, radio_pulso / 14.0), 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(onda, "modulate:a", 0.0, 0.26)
		tw.chain().tween_callback(onda.queue_free)
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e is Node2D and is_instance_valid(e) and not e.is_queued_for_deletion():
			if global_position.distance_to((e as Node2D).global_position) <= radio_pulso:
				if e.has_method("recibir_dano"):
					e.recibir_dano(dano_pulso, self)


func _actualizar_bonos_dinamicos_reliquias(delta: float) -> void:
	if _cd_pulso_coraza_queratina > 0.0:
		_cd_pulso_coraza_queratina = maxf(0.0, _cd_pulso_coraza_queratina - delta)
	if vida_actual <= 0.0:
		return

	# 1) Corazón de Hemoglobina Carmesí (Lyra): % de vida máxima convertida en ataque (dinámico con Cosecha Desatada)
	if bono_dano_por_vida_max > 0.0:
		var nuevo_bono_hp_atk: float = vida_maxima * (bono_dano_por_vida_max / 100.0)
		if absf(nuevo_bono_hp_atk - _bono_atk_corazon_carmesi) > 0.01:
			poder_ataque = maxf(0.0, poder_ataque - _bono_atk_corazon_carmesi) + nuevo_bono_hp_atk
			_bono_atk_corazon_carmesi = nuevo_bono_hp_atk
	elif _bono_atk_corazon_carmesi > 0.0:
		poder_ataque = maxf(0.0, poder_ataque - _bono_atk_corazon_carmesi)
		_bono_atk_corazon_carmesi = 0.0

	# 2) Coraza de Queratina Regenerativa (Phagos): regeneración continua proporcional a defensa
	if bono_regen_pulso_por_defensa > 0.0 and vida_actual < vida_maxima:
		var regen_def: float = maxf(0.0, defensa) * (bono_regen_pulso_por_defensa / 100.0)
		if regen_def > 0.0:
			vida_actual = minf(vida_maxima, vida_actual + regen_def * delta)
			actualizar_interfaz_visual()

	# 3) Núcleo de Égida Reactiva (Universal): +% ATK y +% vel. ataque mientras tenga cualquier escudo activo
	var con_escudo: bool = tiene_algun_escudo_activo()
	if bono_overdrive_con_escudo > 0.0 and con_escudo:
		if not _overdrive_escudo_activo:
			_overdrive_escudo_activo = true
			_bono_atk_overdrive_escudo = poder_ataque * (bono_overdrive_con_escudo / 100.0)
			poder_ataque += _bono_atk_overdrive_escudo
			var factor_spd: float = 1.0 + (bono_overdrive_con_escudo * 0.65 / 100.0)
			tiempo_entre_ataques = maxf(0.18, tiempo_entre_ataques / factor_spd)
	elif _overdrive_escudo_activo:
		_overdrive_escudo_activo = false
		poder_ataque = maxf(0.0, poder_ataque - _bono_atk_overdrive_escudo)
		_bono_atk_overdrive_escudo = 0.0
		var factor_spd_rev: float = 1.0 + (bono_overdrive_con_escudo * 0.65 / 100.0)
		tiempo_entre_ataques = tiempo_entre_ataques * factor_spd_rev

	# 4) Esfera de Resonancia Pura (Aura): aliados con escudo reciben reducción de enfriamiento según % vel. ataque de Aura
	if con_escudo and is_inside_tree():
		var bono_cd_max: float = 0.0
		for h in get_tree().get_nodes_in_group("heroes"):
			if h != null and is_instance_valid(h) and not h.is_queued_for_deletion():
				if "vida_actual" in h and float(h.vida_actual) <= 0.0:
					continue
				if "bono_escudo_duracion_cd_vel" in h and float(h.bono_escudo_duracion_cd_vel) > 0.0:
					var vel_pct: float = maxf(0.0, float(h.bono_velocidad_ataque_equipamiento))
					var cd_extra: float = clampf(0.10 + vel_pct * 0.008, 0.10, 0.55)
					bono_cd_max = maxf(bono_cd_max, cd_extra)
		if bono_cd_max > 0.0:
			var ahorro: float = delta * bono_cd_max
			if tiempo_recarga_actual > 0.0:
				tiempo_recarga_actual = maxf(0.0, tiempo_recarga_actual - ahorro)
				if tiempo_recarga_actual <= 0.0:
					habilidad_lista = true
			if "cooldown_rafaga_restante" in self and float(get("cooldown_rafaga_restante")) > 0.0:
				set("cooldown_rafaga_restante", maxf(0.0, float(get("cooldown_rafaga_restante")) - ahorro))
			if "cooldown_provocacion_restante" in self and float(get("cooldown_provocacion_restante")) > 0.0:
				set("cooldown_provocacion_restante", maxf(0.0, float(get("cooldown_provocacion_restante")) - ahorro))
			if "cooldown_escudo_aliados_restante" in self and float(get("cooldown_escudo_aliados_restante")) > 0.0:
				set("cooldown_escudo_aliados_restante", maxf(0.0, float(get("cooldown_escudo_aliados_restante")) - ahorro))


## Pulso de curación en radio para el héroe y aliados
func _emitir_pulso_aura_curacion(cantidad: float) -> void:
	curar_vida(cantidad)
	var heroes = get_tree().get_nodes_in_group("heroes")
	for h in heroes:
		if h != self and is_instance_valid(h) and global_position.distance_to(h.global_position) <= 180.0:
			if h.has_method("curar_vida"):
				h.curar_vida(cantidad)


# ==============================================================================
# EFECTO VISUAL DE SUBIDA DE NIVEL (FLECHA AZUL CLARO HACIA ARRIBA + NIVEL)
# ==============================================================================
func _al_heroe_subio_nivel_global(id_h: String, nuevo_nivel: int) -> void:
	if id_h == id_heroe or (id_heroe == "lyra" and id_h == "lyra") or (id_heroe == "macrofago" and id_h == "macrofago") or (id_heroe == "dendritica" and id_h == "dendritica"):
		mostrar_efecto_subir_nivel(nuevo_nivel)


func mostrar_efecto_subir_nivel(_nuevo_nivel: int) -> void:
	if not is_inside_tree():
		return

	# Contenedor del efecto flotante
	var contenedor_fx: Node2D = Node2D.new()
	contenedor_fx.name = "EfectoSubirNivel"
	contenedor_fx.position = Vector2(0.0, -25.0)
	contenedor_fx.z_index = 10 # Por encima de personajes e interfaz flotante de vida
	add_child(contenedor_fx)

	# Sprite con la flecha azul claro gruesa y la palabra 'NIVEL'
	var spr: Sprite2D = Sprite2D.new()
	spr.name = "SpriteFlecha"
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var r_tex: String = "res://sprites/UI/efecto_subir_nivel.png"
	if ResourceLoader.exists(r_tex):
		spr.texture = load(r_tex)
	spr.scale = Vector2(0.6, 0.6)
	spr.modulate = Color(1.0, 1.0, 1.0, 0.0)
	contenedor_fx.add_child(spr)

	# Texto flotante del número de nivel (ej. "¡LVL 3!" en dorado/cian)
	var label_nivel: Label = Label.new()
	label_nivel.text = "¡LVL %d!" % _nuevo_nivel
	label_nivel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_nivel.position = Vector2(-40.0, 12.0)
	label_nivel.custom_minimum_size = Vector2(80.0, 20.0)
	label_nivel.add_theme_font_size_override("font_size", 12)
	label_nivel.add_theme_color_override("font_color", Color(1.0, 0.9, 0.3))
	label_nivel.add_theme_color_override("font_shadow_color", Color(0.0, 0.1, 0.3, 0.9))
	label_nivel.add_theme_constant_override("shadow_offset_x", 1)
	label_nivel.add_theme_constant_override("shadow_offset_y", 1)
	label_nivel.modulate.a = 0.0
	contenedor_fx.add_child(label_nivel)

	# Animación: aparecer con escala, elevarse hacia arriba suavemente y desvanecerse
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	# Entrada rápida
	tween.tween_property(spr, "scale", Vector2(1.15, 1.15), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(spr, "modulate:a", 1.0, 0.2)
	tween.tween_property(label_nivel, "modulate:a", 1.0, 0.2)
	# Elevación de la flecha hacia arriba
	tween.tween_property(contenedor_fx, "position:y", -75.0, 1.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Desvanecimiento hacia el final
	tween.chain().tween_interval(0.4)
	tween.chain().tween_property(spr, "modulate:a", 0.0, 0.35)
	tween.parallel().tween_property(label_nivel, "modulate:a", 0.0, 0.35)
	tween.chain().tween_callback(contenedor_fx.queue_free)


# ==============================================================================
# MÉTODOS DE MEJORAS ESPECIALES DE HÉROE (MUNDO 2 Y MUNDO 3)
# ==============================================================================

## 1. Enlace de Escudo Compartido (Phagos - Mundo 2): Mitiga daño recibido en aliados
func aplicar_enlace_escudo(duracion: float, mitigacion: float = 0.35) -> void:
	temporizador_enlace_escudo = maxf(temporizador_enlace_escudo, duracion)
	porcentaje_mitigacion_enlace = mitigacion
	_mostrar_destello_enlace_escudo()


func _mostrar_destello_enlace_escudo() -> void:
	var flash = Line2D.new()
	flash.width = 2.5
	flash.default_color = Color(0.4, 1.1, 1.5, 0.85)
	var pts: PackedVector2Array = PackedVector2Array()
	for i in range(13):
		var a = float(i) * TAU / 12.0
		pts.append(Vector2(cos(a) * 18.0, sin(a) * 18.0))
	flash.points = pts
	flash.position = Vector2(0, -16)
	add_child(flash)

	var tw = flash.create_tween()
	tw.set_parallel(true)
	tw.tween_property(flash, "scale", Vector2(1.6, 1.6), 0.35)
	tw.tween_property(flash, "modulate:a", 0.0, 0.35)
	tw.finished.connect(flash.queue_free)


## 2. Sobrecarga de Respuesta Inmune (Lyra - Mundo 2: Cada 3 bajas, permanente y acumulable)
## Qué hace: Aplica puntos fijos permanentes de daño de ataque y velocidad de ataque (ataques/seg) al héroe.
## Para qué sirve: Acumular mejoras equilibradas para Lyra y sus aliados cada vez que Lyra elimina 3 enemigos.
## Cómo funciona: Suma bono_dano_fijo a poder_ataque y suma bono_vel_ataque a la velocidad base (1 / tiempo_entre_ataques),
##                 recalculando tiempo_entre_ataques con piso mínimo seguro de 0.28s.
func aplicar_sobrecarga_inmune(bono_dano_fijo: float = 1.5, bono_vel_ataque: float = 0.05, mostrar_feedback: bool = true) -> void:
	poder_ataque += bono_dano_fijo
	if desatada_activa:
		poder_ataque_base += bono_dano_fijo / maxf(0.1, multiplicador_dano_desatada)
	else:
		poder_ataque_base = poder_ataque
	var vel_actual: float = 1.0 / maxf(0.28, tiempo_entre_ataques)
	var nueva_vel: float = vel_actual + bono_vel_ataque
	tiempo_entre_ataques = maxf(0.28, 1.0 / maxf(0.1, nueva_vel))
	if not desatada_activa:
		tiempo_ataques_base = tiempo_entre_ataques
	if not mostrar_feedback:
		return
	_mostrar_destello_sobrecarga_inmune()


func _terminar_sobrecarga_inmune() -> void:
	# Sobrecarga Inmune ahora es permanente y acumulable; no se revierte.
	temporizador_sobrecarga_inmune = 0.0
	sobrecarga_inmune_activa = false


# Qué hace: Muestra una flecha morada hacia arriba con los textos "+ATK" y "+VEL" debajo sobre el héroe.
# Para qué sirve: Indicar visualmente sobre cada héroe vivo el aumento permanente de Sobrecarga Inmune.
# Cómo funciona: Crea un Node2D temporal con un Polygon2D de flecha morada y un Label "+ATK\n+VEL" que sube y se desvanece.
func _mostrar_destello_sobrecarga_inmune() -> void:
	if not is_inside_tree():
		return

	var contenedor_fx: Node2D = Node2D.new()
	contenedor_fx.name = "EfectoSobrecargaInmune"
	contenedor_fx.position = Vector2(0.0, -34.0)
	contenedor_fx.z_index = 12
	contenedor_fx.modulate = Color(1.0, 1.0, 1.0, 0.0)
	add_child(contenedor_fx)

	# Flecha morada apuntando hacia arriba
	var flecha: Polygon2D = Polygon2D.new()
	flecha.name = "FlechaMorada"
	flecha.color = Color(0.76, 0.30, 1.0, 1.0)
	flecha.position = Vector2(0.0, -10.0)
	flecha.polygon = PackedVector2Array([
		Vector2(0.0, -12.0),   # Punta superior
		Vector2(9.0, -2.0),    # Ala derecha
		Vector2(3.5, -2.0),    # Cuello derecho
		Vector2(3.5, 7.0),     # Base derecha
		Vector2(-3.5, 7.0),    # Base izquierda
		Vector2(-3.5, -2.0),   # Cuello izquierdo
		Vector2(-9.0, -2.0)    # Ala izquierda
	])
	contenedor_fx.add_child(flecha)

	# Borde sutil brillante de la flecha para que resalte sobre cualquier fondo
	var borde_flecha: Line2D = Line2D.new()
	borde_flecha.width = 1.5
	borde_flecha.closed = true
	borde_flecha.default_color = Color(0.95, 0.72, 1.0, 0.95)
	borde_flecha.points = flecha.polygon
	flecha.add_child(borde_flecha)

	# Textos "+ATK" y "+VEL" debajo de la flecha morada
	var label_stats: Label = Label.new()
	label_stats.name = "TextoStats"
	label_stats.text = "+ATK\n+VEL"
	label_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_stats.position = Vector2(-36.0, 0.0)
	label_stats.custom_minimum_size = Vector2(72.0, 28.0)
	label_stats.add_theme_font_size_override("font_size", 10)
	label_stats.add_theme_color_override("font_color", Color(0.88, 0.56, 1.0))
	label_stats.add_theme_color_override("font_outline_color", Color(0.16, 0.02, 0.28, 0.95))
	label_stats.add_theme_constant_override("outline_size", 3)
	contenedor_fx.add_child(label_stats)

	# Animación: aparecer, subir un poco y desvanecerse
	var tw: Tween = contenedor_fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(contenedor_fx, "modulate:a", 1.0, 0.14)
	tw.tween_property(contenedor_fx, "position:y", -68.0, 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(contenedor_fx, "modulate:a", 0.0, 0.28)
	tw.chain().tween_callback(contenedor_fx.queue_free)


## 3. Sobrecarga Final (Lyra - Mundo 3: Al activar Desatada)
func activar_sobrecarga_final(duracion: float = 10.0, prob_crit: float = 0.35, bono_vel: float = 0.30) -> void:
	if not sobrecarga_final_activa:
		sobrecarga_final_activa = true
		_bono_crit_sobrecarga = prob_crit
		bono_probabilidad_critico += _bono_crit_sobrecarga
		_bono_vel_sobrecarga_pct = bono_vel
		_bono_vel_sobrecarga_final = 0.0
		_mostrar_destello_sobrecarga_final()
		_aplicar_contorno_sobrecarga_final()


func desactivar_sobrecarga_final() -> void:
	if sobrecarga_final_activa:
		sobrecarga_final_activa = false
		bono_probabilidad_critico = maxf(0.0, bono_probabilidad_critico - _bono_crit_sobrecarga)
		_bono_crit_sobrecarga = 0.0
		_bono_vel_sobrecarga_pct = 0.0
		_bono_vel_sobrecarga_final = 0.0
	_quitar_contorno_sobrecarga_final()


## Qué hace: Aplica un brillo morado pulsante en el contorno del sprite del héroe durante Sobrecarga Final.
## Para qué sirve: Mostrar visualmente el estado potenciado alrededor de la silueta exacta de cada héroe.
## Cómo funciona: Usa el shader aura_desatada.gdshader sobre Visual/Sprite2D (o sprite_personaje) guardando su material previo.
func _aplicar_contorno_sobrecarga_final() -> void:
	var objetivo: CanvasItem = get_node_or_null("Visual/AnimatedSprite2D")
	if objetivo == null or not objetivo.visible:
		objetivo = get_node_or_null("Visual/Sprite2D")
	if objetivo == null:
		objetivo = sprite_personaje
	if objetivo == null or not is_instance_valid(objetivo):
		return

	_sprite_contorno_sobrecarga = objetivo
	if objetivo.material != _material_contorno_sobrecarga:
		_material_previo_sobrecarga = objetivo.material

	var shader_aura: Shader = load("res://shaders/aura_desatada.gdshader")
	if shader_aura == null:
		return
	_material_contorno_sobrecarga = ShaderMaterial.new()
	_material_contorno_sobrecarga.shader = shader_aura
	_material_contorno_sobrecarga.set_shader_parameter("color_aura", Color(0.75, 0.12, 1.0, 1.0))
	var es_anim_remake: bool = objetivo is AnimatedSprite2D
	_material_contorno_sobrecarga.set_shader_parameter("grosor_min", 22.0 if es_anim_remake else 1.2)
	_material_contorno_sobrecarga.set_shader_parameter("grosor_max", 42.0 if es_anim_remake else 2.6)
	_material_contorno_sobrecarga.set_shader_parameter("velocidad_pulso", 12.0)
	_material_contorno_sobrecarga.set_shader_parameter("intensidad_brillo", 2.6)
	objetivo.material = _material_contorno_sobrecarga


## Qué hace: Restaura el material original del sprite del héroe al terminar Sobrecarga Final.
## Para qué sirve: Dejar el contorno limpio cuando concluye la habilidad o cae el héroe.
## Cómo funciona: Reasigna _material_previo_sobrecarga si el sprite aún tiene _material_contorno_sobrecarga.
func _quitar_contorno_sobrecarga_final() -> void:
	if _sprite_contorno_sobrecarga != null and is_instance_valid(_sprite_contorno_sobrecarga):
		if _sprite_contorno_sobrecarga.material == _material_contorno_sobrecarga:
			_sprite_contorno_sobrecarga.material = _material_previo_sobrecarga
	_sprite_contorno_sobrecarga = null
	_material_previo_sobrecarga = null
	_material_contorno_sobrecarga = null


func _mostrar_destello_sobrecarga_final() -> void:
	var estrella = Line2D.new()
	estrella.width = 2.0
	estrella.default_color = Color(0.9, 0.4, 1.4, 0.95)
	estrella.points = PackedVector2Array([Vector2(-14, 0), Vector2(14, 0), Vector2(0, 0), Vector2(0, -14), Vector2(0, 14)])
	estrella.position = Vector2(0, -20)
	add_child(estrella)

	var tw = estrella.create_tween()
	tw.set_parallel(true)
	tw.tween_property(estrella, "scale", Vector2(2.0, 2.0), 0.35)
	tw.tween_property(estrella, "modulate:a", 0.0, 0.35)
	tw.finished.connect(estrella.queue_free)


## 4. Cálculo de Daño con Probabilidad Crítica
func calcular_dano_con_critico(dano_base: float, pos_objetivo: Vector2 = Vector2.ZERO) -> float:
	if bono_probabilidad_critico > 0.0 and randf() < bono_probabilidad_critico:
		var dano_crit: float = dano_base * multiplicador_critico
		var escena_raiz = _obtener_escena_actual()
		if escena_raiz != null:
			var script_num = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
			if script_num != null and script_num.has_method("crear_texto"):
				var p: Vector2 = pos_objetivo if pos_objetivo != Vector2.ZERO else (global_position + Vector2(0, -30))
				script_num.crear_texto(escena_raiz, p + Vector2(0, -24), "¡CRÍTICO!", Color(1.5, 1.2, 0.3), 13)
		return dano_crit
	return dano_base
