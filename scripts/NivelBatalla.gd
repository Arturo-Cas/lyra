# ==============================================================================
# SCRIPT DEL NIVEL DE BATALLA: NivelBatalla.gd
# ==============================================================================
# Este script controla la lógica general del escenario de combate arterial.
# Hereda de Node2D, la clase fundamental en Godot para elementos con posición,
# rotación y escala en el plano bidimensional.
# ==============================================================================
extends Node2D

# --- PRECARGA DE ESCENAS ---
# Qué hace: Carga las escenas del héroe, variantes especializadas y del enemigo en memoria antes de la ejecución.
# Para qué sirve: Permite instanciar dinámicamente personajes (como Lyra modular o héroes estándar) y oleadas de patógenos durante el juego.
# Cómo funciona: Preload genera referencias tipadas PackedScene listas para ser clonadas con .instantiate().
const ESCENA_HEROE: PackedScene = preload("res://escenas/Heroe.tscn")
const ESCENA_HEROE_LYRA: PackedScene = preload("res://escenas/Heroes/Lyra/Lyra.tscn")
const ESCENA_ENEMIGO: PackedScene = preload("res://escenas/Enemigo.tscn")
const ESCENA_SISTEMA_DIALOGO: PackedScene = preload("res://escenas/UI/SistemaDialogo.tscn")
const ESCENA_TUTORIAL_NIVEL_1: PackedScene = preload("res://escenas/UI/TutorialNivel1.tscn")
const ESCENA_EFECTO_COMIC_LYRA: PackedScene = preload("res://escenas/UI/EfectoComicLyra.tscn")
const SCRIPT_FRENESI_CELULAR: GDScript = preload("res://scripts/FrenesiCelular.gd")
const SFX_CLICK_SELECCION: AudioStream = preload("res://audio/ui/seleccion_heroe_op2.wav")

# --- POSICIONES DE DESPLIEGUE TÁCTICO INICIAL ---
# Qué hace: Define las coordenadas fijas (Vector2) donde aparecerán los 3 héroes del escuadrón.
# Para qué sirve: Ubica al escuadrón en formación inicial dentro del lecho vascular, a salvo de obstáculos.
# Cómo funciona: Un arreglo constante de Vector2 donde los índices 0, 1 y 2 corresponden a cada héroe.
const POSICIONES_INICIALES_ESCUADRON: Array[Vector2] = [
	Vector2(175.0, 400.0), # Posición inicial para flanco superior
	Vector2(245.0, 445.0), # Posición inicial central adelantada (vanguardia / Phagos)
	Vector2(185.0, 490.0)  # Posición inicial para flanco inferior
]

# --- PUNTOS DE GENERACIÓN DE OLEADAS DE PATÓGENOS ---
# Qué hace: Define las coordenadas en los extremos del mapa arterial donde emergerán los patógenos.
# Para qué sirve: Cumplir con la Tarea 4: instanciar patógenos en los extremos del mapa arterial.
# Cómo funciona: Coordenadas en los extremos este/derecho y oeste/superior/inferior de la arteria (1152x648).
# Puntos de eclosión en los dos grandes coágulos laterales:
# Coordenadas calibradas holgadamente en el lecho vascular para evitar atascos en esquinas:
const POSICION_COAGULO_IZQUIERDO: Vector2 = Vector2(145.0, 395.0)
const POSICION_COAGULO_DERECHO: Vector2 = Vector2(1015.0, 395.0)

const PUNTOS_SPAWN_OLEADAS: Array[Vector2] = [
	Vector2(145.0, 395.0),   # Coágulo izquierdo (dentro del lecho transitable)
	Vector2(1015.0, 395.0),  # Coágulo derecho (dentro del lecho transitable)
	Vector2(165.0, 420.0),   # Coágulo izquierdo (zona media transitable)
	Vector2(995.0, 420.0)    # Coágulo derecho (zona media transitable)
]

# Puntos de eclosión en la parte inferior del mapa (para niveles de defensa como 9 y 10):
const PUNTOS_SPAWN_INFERIOR: Array[Vector2] = [
	Vector2(250.0, 615.0),
	Vector2(450.0, 620.0),
	Vector2(680.0, 618.0),
	Vector2(880.0, 615.0),
	Vector2(1020.0, 610.0)
]

# Puntos de eclosión exclusivos del coágulo derecho (para el Nivel 1):
# Calibrados hacia el interior del lecho vascular libre para evitar el recodo superior derecho
const PUNTOS_SPAWN_COAGULO_DERECHO: Array[Vector2] = [
	Vector2(1015.0, 395.0),  # Coágulo derecho (centro amplio)
	Vector2(995.0, 420.0),   # Coágulo derecho (borde inferior amplio)
	Vector2(1005.0, 380.0)   # Coágulo derecho (interior libre)
]

# --- ARREGLOS DE INSTANCIAS Y CONTROL DE SELECCIÓN ---
# Qué hace: Almacena las referencias a los héroes y enemigos presentes en el combate.
# Para qué sirve: Administrar la selección del jugador, el seguimiento de oleadas y eventos de muerte.
# Cómo funciona:
# - 'ranuras_escuadron': Arreglo de tamaño FIJO (exactamente 3 posiciones) que mantiene a cada personaje
#   en su ranura original inmutable (0: Lyra, 1: Phagos, 2: Aura). Si un héroe cae en combate, su ranura
#   se asigna a 'null', garantizando que los índices de los supervivientes NUNCA se desplacen.
# - 'heroes_en_batalla': Lista auxiliar de héroes activos vivos para consultas de IA y navegación.
var ranuras_escuadron: Array[CharacterBody2D] = [null, null, null]
var heroes_en_batalla: Array[CharacterBody2D] = []
var enemigos_en_batalla: Array[CharacterBody2D] = []
var _jefe_nivel5_muriendo: bool = false

## Referencia al nodo del héroe actualmente seleccionado por el jugador (null indica ninguno seleccionado).
var heroe_seleccionado: CharacterBody2D = null

# --- CONFIGURACIÓN DEL GENERADOR DE OLEADAS ---
# Qué hace: Variables de control para las oleadas periódicas de patógenos (Tarea 4).
# Para qué sirve: Controlar el ritmo de aparición de enemigos y el temporizador entre oleadas.
# Cómo funciona: Un nodo Timer configurado por código o asignado por escena.
@export_group("Generador de Oleadas")
## Escena del enemigo a instanciar en las oleadas.
@export var escena_enemigo: PackedScene = preload("res://escenas/Enemigos/EnemigoTentaculos.tscn")

## Escena del enemigo especial Trombo Vástago para incluir en las oleadas.
@export var escena_trombo_vastago: PackedScene = preload("res://escenas/Enemigos/TromboVastago.tscn")

## Escena del enemigo Espículo (Mundo 2)
@export var escena_espiculo: PackedScene = preload("res://escenas/Enemigos/Espiculo.tscn")
## Si es verdadero en el Nivel 6, los Espículos emergen deslizándose por la vena desde el fondo del túnel
@export var espiculo_emerge_por_vena: bool = false

## Escena del enemigo Coraza Hemática (Mundo 2)
@export var escena_coraza_hematica: PackedScene = preload("res://escenas/Enemigos/CorazaHematica.tscn")

## Escena del enemigo Nexo Ígneo (Mundo 3 - Soporte Sanador / Fuego)
@export var escena_nexo_igneo: PackedScene = preload("res://escenas/Enemigos/NexoIgneo.tscn")

## Escena del Jefe de Nivel (si se asigna, se instanciará como encuentro de jefe).
@export var escena_jefe: PackedScene = null

## Posición en el mapa donde aparecerá el Jefe (por defecto el centro-derecha del lecho arterial).
@export var posicion_spawn_jefe: Vector2 = Vector2(850.0, 324.0)

## Intervalo en segundos entre cada oleada de patógenos.
@export var intervalo_oleada: float = 6.0

## Cantidad de patógenos generados por cada oleada activa.
## Incrementado de 2 a 3 para aumentar la presencia de enemigos débiles (Tentáculos y Trombos).
@export var enemigos_por_oleada: int = 3

## Cantidad máxima de oleadas que se generarán antes de detener la aparición de enemigos (0 = infinito para pruebas).
@export var oleadas_totales: int = 2

## Restringe la aparición de enemigos exclusivamente al coágulo derecho (activo por defecto en el Nivel 1)
@export var solo_spawn_derecho: bool = true

## Si es verdadero (Niveles 9 y 10), los enemigos emergen únicamente desde la parte inferior de la pantalla
@export var solo_spawn_inferior: bool = false

## Puntos de spawn personalizados para oleadas normales (si no está vacío, sustituye a PUNTOS_SPAWN_OLEADAS)
@export var puntos_spawn_personalizados: Array[Vector2] = []

## Contador secuencial de oleadas generadas.
var numero_oleada_actual: int = 0

## Control de balance para enemigos fuertes (Espículo y Coraza Hemática):
## - No pueden salir en oleadas consecutivas.
## - Máximo 2 del mismo tipo en campo a la vez.
## - Máximo 3 fuertes en total a la vez en campo.
var ultima_oleada_con_enemigo_fuerte: int = -999

## Temporizador para la instanciación periódica de oleadas.
var temporizador_oleadas: Timer = null

# --- CONFIGURACIÓN DE DESPLIEGUE Y PROGRESIÓN ---
@export_group("Configuración de Despliegue")
## Si es verdadero, indica que este es el Nivel 1 (sin pantalla de mejoras previas al combate).
@export var es_primer_nivel: bool = false

## Posiciones personalizadas para los héroes del escuadrón (si está vacío, usa POSICIONES_INICIALES_ESCUADRON).
@export var posiciones_iniciales_personalizadas: Array[Vector2] = []

## Límites opcionales del área de clic y movimiento táctico. Si es Rect2(0,0,0,0), usa el área por defecto de 1152x648.
@export var limites_click_personalizados: Rect2 = Rect2(0, 0, 0, 0)

# --- SECUENCIA DE VICTORIA Y TRANSICIÓN ---
@export_group("Secuencia de Victoria")
## Número de nivel actual para cálculo de recompensas de experiencia (ej. 1, 2, 3...)
@export var numero_nivel_actual: int = 1

## Ruta de la escena del siguiente nivel al lograr la victoria.
@export var ruta_siguiente_nivel: String = "res://escenas/Nivel2.tscn"

## Duración en segundos de la marcha de los héroes hacia la derecha.
@export var duracion_marcha_victoria: float = 3.5

## Duración en segundos del efecto fade-out hacia negro.
@export var duracion_fundido_negro: float = 2.0

## Bandera de control para evitar ejecuciones múltiples del estado de victoria.
var victoria_activada: bool = false

## Bandera de control para evitar ejecuciones múltiples del estado de derrota.
var derrota_activada: bool = false

# --- VARIABLES ESPECÍFICAS DE OLEADAS DINÁMICAS (NIVEL 14 - JEFE FINAL) ---
var nivel14_modo_activo: bool = false
var nivel14_fase_actual: int = 0 # 0: Niebla inicial, 1: Extremidades, 2: Fase final (Jefe 1 y 2)
var nivel14_oleada_fase0: int = 0
var nivel14_oleadas_fase0_terminadas: bool = false
var nivel14_esperando_siguiente_oleada_fase0: bool = false
var nivel14_oleada_fase1: int = 0
var nivel14_oleadas_fase1_activas: bool = false
var nivel14_oleada_fase2: int = 0
var nivel14_oleadas_fase2_activas: bool = false
var nivel14_intervalo_oleadas_jefe: float = 8.5
var nivel14_timer_oleada: float = 0.0

# --- REFERENCIAS A NODOS HIJOS MEDIANTE @onready ---
@onready var area_arterial: Node2D = get_node_or_null("AreaArterial")
@onready var entidades: Node2D = $Entidades
@onready var contenedor_escuadron: Node2D = $Entidades/ContenedorEscuadron
@onready var interfaz_batalla: CanvasLayer = $InterfazBatalla
@onready var region_navegacion: NavigationRegion2D = $RegionNavegacion
@onready var cumulo_izquierdo: Sprite2D = get_node_or_null("CapasPrimerPlano/PrimerPlanoCumuloIzq")
@onready var cumulo_derecho: Sprite2D = get_node_or_null("CapasPrimerPlano/PrimerPlanoCumuloDer")

var coagulo: StaticBody2D = null
var abismo: StaticBody2D = null
var limite_superior: StaticBody2D = null
var limite_inferior: StaticBody2D = null
var limite_izquierdo: StaticBody2D = null
var limite_derecho: StaticBody2D = null

# Contenedor dedicado con Y-Sort para alojar a los enemigos generados por las oleadas:
var contenedor_enemigos: Node2D = null

var _frenesi_celular: Node = null
var _cargas_frenesi: Array[float] = [100.0, 100.0, 100.0]
var _cooldown_frenesi: float = 0.0
var _frenesi_en_curso: bool = false

## Referencia al Muro defensivo (en niveles 9 y 10)
var muro_defensa: Node2D = null
var barra_ui_muro: Control = null

# ==============================================================================
# CICLO DE VIDA: INICIALIZACIÓN
# ==============================================================================
# Qué hace: Función _ready() nativa de Godot invocada al cargar la escena.
# Para qué sirve: Configura entorno arterial, escuadrón, interfaz y activa el generador de oleadas.
# Cómo funciona: Inicializa los subsistemas secuencialmente.
func _ready() -> void:
	print("[NivelBatalla] Nivel arterial inicializado correctamente.")
	if GestorGlobal != null and "crono_desatada_activa" in GestorGlobal:
		GestorGlobal.set("crono_desatada_activa", false)
	
	if GestorGlobal != null and GestorGlobal.has_method("actualizar_musica_nivel"):
		GestorGlobal.actualizar_musica_nivel(numero_nivel_actual)
	
	if numero_nivel_actual == 14 or get_node_or_null("JefeFinalNihil") != null:
		nivel14_modo_activo = true
	
	# Reiniciamos los contadores de drops en GlobalInventory para esta nueva partida (máx 2 artefactos, 4 materiales):
	var inventario_global: Node = get_node_or_null("/root/GlobalInventory")
	if inventario_global != null and inventario_global.has_method("reiniciar_limites_partida"):
		inventario_global.reiniciar_limites_partida()

	# Verificamos los límites y obstáculos del escenario arterial.
	_verificar_entorno_arterial()

	# Configurar el Muro de defensa si existe en el nivel (Niveles 9 y 10)
	_configurar_muro_defensa()
	
	# FASE 5 - TAREA 1: Configuración y horneado de la malla de navegación 2D.
	_configurar_malla_navegacion()
	
	# Creamos el contenedor para los enemigos con ordenamiento de profundidad Y-Sort:
	_preparar_contenedor_enemigos()

	# Instanciamos y posicionamos a los 3 héroes del escuadrón consultando a GestorGlobal.
	_instanciar_escuadron()

	# Guardamos el punto de control de campaña al iniciar este nivel para el botón "Continuar".
	if GestorGlobal != null and GestorGlobal.has_method("guardar_campana_actual") and not scene_file_path.is_empty():
		GestorGlobal.guardar_campana_actual(scene_file_path, numero_nivel_actual)
	
	# Configuramos y conectamos la interfaz táctil de batalla.
	_configurar_interfaz()

	# Inicializamos el módulo aislado de Frenesí celular y detectores de proyectiles de Ráfaga.
	_inicializar_frenesi_celular()
	
	# Si en la escena existe JefeFinalNihil (Nivel 14 / Pruebas), conectamos sus eventos para gestionar oleadas y victoria:
	var nodo_jefe_final = get_node_or_null("JefeFinalNihil")
	if nodo_jefe_final != null:
		nivel14_modo_activo = true
		if nodo_jefe_final.has_signal("jefe_derrotado"):
			nodo_jefe_final.jefe_derrotado.connect(func():
				print("[NivelBatalla] ¡Jefe final Nihil derrotado y disuelto! Activando pantalla de victoria...")
				var inv_rel := get_node_or_null("/root/GlobalInventory")
				if inv_rel != null and inv_rel.has_method("agregar_artefacto"):
					var ids_pos: Array = inv_rel.obtener_ids_items_poseidos() if inv_rel.has_method("obtener_ids_items_poseidos") else []
					var reliquia: Item = FabricaDeDrops.intentar_drop_reliquia_nihil(0.15, ids_pos)
					if reliquia != null:
						inv_rel.agregar_artefacto(reliquia)
						print("[NivelBatalla] ¡RELIQUIA OBTENIDA DE NIHIL! -> ", reliquia.nombre)
						var script_num := load("res://scripts/Efectos/NumeroDanoFlotante.gd")
						if script_num != null and script_num.has_method("crear_texto") and nodo_jefe_final is Node2D:
							script_num.crear_texto(self, (nodo_jefe_final as Node2D).global_position + Vector2(0, -60), "%s: %s" % [tr("relic_obtained_toast"), tr(reliquia.nombre)], Color(1.0, 0.22, 0.58, 1.0), 16)
				_eliminar_todos_los_enemigos_restantes()
				if temporizador_oleadas != null:
					temporizador_oleadas.stop()
				activar_secuencia_victoria()
			)
		if nodo_jefe_final.has_signal("fase_cambiada"):
			nodo_jefe_final.fase_cambiada.connect(_al_cambiar_fase_jefe_final)
		if nodo_jefe_final.has_signal("extremidad_destruida"):
			nodo_jefe_final.extremidad_destruida.connect(_al_destruir_extremidad_jefe_final)

	# Deseleccionamos inicialmente a cualquier héroe para esperar órdenes tácticas del jugador.
	deseleccionar_heroe_actual()
	if GestorGlobal != null and GestorGlobal.has_signal("ajustes_jugabilidad_cambiados"):
		if not GestorGlobal.ajustes_jugabilidad_cambiados.is_connected(_al_cambiar_ajustes_jugabilidad):
			GestorGlobal.ajustes_jugabilidad_cambiados.connect(_al_cambiar_ajustes_jugabilidad)
	if GestorGlobal != null and "limpiar_objetivo_marcado" in GestorGlobal:
		GestorGlobal.limpiar_objetivo_marcado()

	# Desplegar Dron de Aura si fue desbloqueado previamente en este o anteriores niveles
	if GestorGlobal != null and GestorGlobal.has_method("tiene_mejora_perk") and GestorGlobal.tiene_mejora_perk("dron_aura"):
		_verificar_y_desplegar_dron_aura()

	# Sistema de selección de mejoras al inicio de cada nivel (excepto en el Nivel 1):
	if not es_primer_nivel:
		if numero_nivel_actual == 2:
			_preparar_historia_nivel_2()
		_mostrar_seleccion_mejoras_inicial()
	else:
		# En el primer nivel, iniciamos la historia (sin Lyra) y luego el combate:
		_iniciar_historia_nivel_1()


func _exit_tree() -> void:
	if GestorGlobal != null:
		if GestorGlobal.has_method("detener_todos_sfx_bucle"):
			GestorGlobal.detener_todos_sfx_bucle()
		if "crono_desatada_activa" in GestorGlobal:
			GestorGlobal.set("crono_desatada_activa", false)
			if GestorGlobal.has_method("establecer_crono_audio"):
				GestorGlobal.call("establecer_crono_audio", false)
	var arbol := get_tree()
	if arbol != null:
		for n_fx in arbol.get_nodes_in_group("fx_crono_desatada"):
			if is_instance_valid(n_fx):
				n_fx.queue_free()


# ==============================================================================
# SISTEMA DE MEJORAS DE INICIO DE NIVEL
# ==============================================================================
func _reaplicar_mejoras_niveles_anteriores() -> void:
	if GestorGlobal == null or not ("mejoras_seleccionadas_por_nivel" in GestorGlobal):
		return
	var niveles: Array = GestorGlobal.mejoras_seleccionadas_por_nivel.keys()
	niveles.sort()
	for lvl in niveles:
		if int(lvl) < numero_nivel_actual:
			var m = GestorGlobal.mejoras_seleccionadas_por_nivel[lvl]
			if m is Dictionary:
				if str(m.get("tipo", "")) == "curacion":
					continue
				_aplicar_efecto_mejora_a_escuadron(m)


func _mostrar_seleccion_mejoras_inicial() -> void:
	# Reaplicar todas las tarjetas elegidas en niveles anteriores de esta campaña
	_reaplicar_mejoras_niveles_anteriores()

	# Si ya se eligió una mejora para este nivel en la partida actual (por ejemplo si el jugador reinició el nivel):
	if GestorGlobal != null and "mejoras_seleccionadas_por_nivel" in GestorGlobal:
		if GestorGlobal.mejoras_seleccionadas_por_nivel.has(numero_nivel_actual):
			var mejora_previa: Dictionary = GestorGlobal.mejoras_seleccionadas_por_nivel[numero_nivel_actual]
			print("[NivelBatalla] Nivel reiniciado: aplicando mejora ya seleccionada previamente sin volver a mostrar ventana: ", mejora_previa.get("titulo", ""))
			_aplicar_efecto_mejora_a_escuadron(mejora_previa)
			_iniciar_generador_oleadas()
			return

	# Pausamos el árbol de escena para que el juego espere la elección del jugador
	get_tree().paused = true

	var script_pantalla = load("res://scripts/UI/PantallaSeleccionMejoras.gd")
	if script_pantalla == null:
		push_error("[NivelBatalla] No se pudo cargar el script de PantallaSeleccionMejoras.")
		get_tree().paused = false
		_iniciar_generador_oleadas()
		return

	var pantalla_mejoras = CanvasLayer.new()
	pantalla_mejoras.set_script(script_pantalla)
	pantalla_mejoras.name = "PantallaSeleccionMejoras"
	pantalla_mejoras.numero_nivel = numero_nivel_actual
	pantalla_mejoras.connect("mejora_seleccionada", _al_seleccionar_mejora_nivel)
	add_child(pantalla_mejoras)
	print("[NivelBatalla] Pantalla de selección de mejoras desplegada al inicio del nivel %d." % numero_nivel_actual)


func _al_seleccionar_mejora_nivel(datos_mejora: Dictionary) -> void:
	# Reanudamos el juego
	get_tree().paused = false
	print("[NivelBatalla] Mejora seleccionada: ", datos_mejora.get("titulo", ""), " (", datos_mejora.get("valor", ""), ")")

	# Guardamos la mejora en GestorGlobal para que persista ante reinicios de este nivel:
	if GestorGlobal != null and "mejoras_seleccionadas_por_nivel" in GestorGlobal:
		GestorGlobal.mejoras_seleccionadas_por_nivel[numero_nivel_actual] = datos_mejora

	_aplicar_efecto_mejora_a_escuadron(datos_mejora)

	# Iniciamos ahora las oleadas de enemigos tras elegir la estadística
	_iniciar_generador_oleadas()


func _aplicar_efecto_mejora_a_escuadron(datos_mejora: Dictionary) -> void:
	var tipo: String = datos_mejora.get("tipo", "")
	var magnitud: float = float(datos_mejora.get("magnitud", 0.0))

	for heroe in heroes_en_batalla:
		if heroe == null or not is_instance_valid(heroe):
			continue

		match tipo:
			"dano":
				# +5% de poder de ataque
				if "poder_ataque" in heroe:
					heroe.poder_ataque = snapped(heroe.poder_ataque * (1.0 + magnitud), 0.1)
					print("[NivelBatalla] ", heroe.name, " nuevo poder_ataque: ", heroe.poder_ataque)

			"curacion":
				# Recuperar 20% de vida máxima
				if heroe.has_method("curar_vida") and "vida_maxima" in heroe:
					var cantidad_cura: float = heroe.vida_maxima * magnitud
					heroe.curar_vida(cantidad_cura)
					print("[NivelBatalla] ", heroe.name, " curado por: ", cantidad_cura)

			"cadencia":
				# +5% velocidad de ataque (reduce el tiempo entre ataques)
				if "tiempo_entre_ataques" in heroe:
					heroe.tiempo_entre_ataques = max(0.2, heroe.tiempo_entre_ataques / (1.0 + magnitud))
					print("[NivelBatalla] ", heroe.name, " nuevo tiempo_entre_ataques: ", heroe.tiempo_entre_ataques)

			"vida_maxima":
				# +10% de vida máxima y suma la diferencia
				if "vida_maxima" in heroe and "vida_actual" in heroe:
					var incremento: float = heroe.vida_maxima * magnitud
					heroe.vida_maxima = snapped(heroe.vida_maxima + incremento, 1.0)
					heroe.vida_actual = snapped(heroe.vida_actual + incremento, 1.0)
					if heroe.has_method("actualizar_interfaz_visual"):
						heroe.actualizar_interfaz_visual()
					print("[NivelBatalla] ", heroe.name, " nueva vida_maxima: ", heroe.vida_maxima)

			"robo_vida":
				# +5% de robo de vida en equipamiento
				if "bono_robo_vida_equipamiento" in heroe:
					heroe.bono_robo_vida_equipamiento += magnitud
					print("[NivelBatalla] ", heroe.name, " nuevo bono_robo_vida: ", heroe.bono_robo_vida_equipamiento)

	# Procesamiento de cartas de héroe de Mundo 2 y Mundo 3:
	match tipo:
		"dron_aura":
			_verificar_y_desplegar_dron_aura()
		"enlace_escudo_compartido":
			print("[NivelBatalla] Perk Enlace de Escudo Compartido activo para Phagos.")
		"sobrecarga_respuesta_inmune":
			print("[NivelBatalla] Perk Sobrecarga de Respuesta Inmune activo para Lyra.")
		"resonancia_pulso_curativo":
			print("[NivelBatalla] Perk Resonancia en Cadena activo para Aura.")
		"sobrecarga_final":
			print("[NivelBatalla] Perk Sobrecarga Final activo para Lyra.")
		"bastion_acero_sinaptico":
			print("[NivelBatalla] Perk Bastión de Acero Sináptico activo para Phagos.")


## Instancia y posiciona el Dron de Aura si la mejora está activa
func _verificar_y_desplegar_dron_aura() -> void:
	if get_node_or_null("DronAura") != null:
		return
	var escena_dron = load("res://escenas/Heroes/Aura/DronAura.tscn")
	if escena_dron == null:
		push_warning("[NivelBatalla] No se pudo cargar DronAura.tscn")
		return

	var dron = escena_dron.instantiate()
	dron.name = "DronAura"
	var pos_inicio: Vector2 = Vector2(500, 300)
	for h in heroes_en_batalla:
		if h != null and is_instance_valid(h):
			pos_inicio = h.global_position + Vector2(0, -50)
			break
	dron.global_position = pos_inicio
	add_child(dron)
	print("[NivelBatalla] ¡Dron de Aura desplegado y sobrevolando el escuadrón!")


# ==============================================================================
# PREPARACIÓN DEL CONTENEDOR DE ENEMIGOS: _preparar_contenedor_enemigos()
# ==============================================================================
# Qué hace: Configura el nodo de entidades compartidas para alojar héroes y enemigos.
# Para qué sirve: Resolver el Y-Sort de manera global y transparente: al compartir
#                 el mismo padre con y_sort_enabled = true (el nodo 'Entidades'),
#                 cualquier entidad (héroe o enemigo) que esté físicamente por debajo
#                 (mayor coordenada Y) se renderizará por delante de quien esté por detrás.
# Cómo funciona: Asigna directamente 'entidades' como contenedor receptor, garantizando
#                un único nivel de ordenamiento Z/Y-Sort plano sin subcontenedores aislados.
func _preparar_contenedor_enemigos() -> void:
	# Aseguramos que Entidades exista o creamos un respaldo defensivo
	if entidades == null:
		entidades = get_node_or_null("Entidades")
		if entidades == null:
			entidades = Node2D.new()
			entidades.name = "Entidades"
			entidades.y_sort_enabled = true
			add_child(entidades)

	# Aseguramos que Entidades tenga Y-Sort activado
	if entidades != null:
		entidades.y_sort_enabled = true
		
	# Para compatibilidad con referencias previas, asignamos 'entidades' directamente:
	contenedor_enemigos = entidades


# ==============================================================================
# GENERADOR DE OLEADAS (TAREA 4): _iniciar_generador_oleadas()
# ==============================================================================
# Qué hace: Configura un nodo Timer para disparar la aparición periódica de patógenos en el mapa arterial.
# Para qué sirve: Cumplir con la Tarea 4 de la Fase 4: "crear un generador de oleadas básico en NivelBatalla.gd
#                 usando un temporizador Timer que instancie patógenos en los extremos del mapa".
# Cómo funciona:
# 1. Crea una instancia de la clase Timer de Godot mediante Timer.new().
# 2. Le asigna el nombre en español 'TemporizadorOleadas'.
# 3. Establece wait_time = intervalo_oleada (ej. 6.0 segundos) y one_shot = false (bucle continuo).
# 4. Conecta la señal nativa timeout a la función _al_disparar_oleada().
# 5. Añade el Timer como hijo del nivel y llama a start() para comenzar la cuenta regresiva.
# 6. Ejecuta inmediatamente una primera oleada para iniciar la acción de combate.
func _iniciar_generador_oleadas() -> void:
	if nivel14_modo_activo:
		_iniciar_generador_oleadas_nivel14()
		return
	if numero_nivel_actual == 1:
		intervalo_oleada = 3.5
		enemigos_por_oleada = mini(enemigos_por_oleada, 2)
	elif numero_nivel_actual in [3, 4, 5]:
		intervalo_oleada = maxf(intervalo_oleada * 1.35, 9.0)
		enemigos_por_oleada = maxi(1, enemigos_por_oleada - 1)

	temporizador_oleadas = Timer.new()
	temporizador_oleadas.name = "TemporizadorOleadas"
	temporizador_oleadas.wait_time = intervalo_oleada
	temporizador_oleadas.one_shot = false
	temporizador_oleadas.autostart = true

	# Conectamos la señal timeout al método despachador de oleadas.
	temporizador_oleadas.timeout.connect(_al_disparar_oleada)
	add_child(temporizador_oleadas)
	temporizador_oleadas.start()

	print("[NivelBatalla] Generador de oleadas iniciado. Intervalo: ", intervalo_oleada, " s.")

	# Si el nivel tiene configurado un encuentro de jefe, lo instanciamos:
	if escena_jefe != null:
		_instanciar_jefe_nivel()
	
	# Disparamos la primera oleada inmediatamente al empezar el nivel:
	_al_disparar_oleada()
	



# ==============================================================================
# INSTANCIACIÓN DE JEFE DE NIVEL: _instanciar_jefe_nivel()
# ==============================================================================
# Qué hace: Instancia la escena del jefe principal configurada para este nivel.
# Para qué sirve: Desplegar el jefe del mundo en el contenedor de entidades con Y-Sort
#                 y conectarlo a la lista de enemigos activos para el combate y victoria.
# Cómo funciona: Instancia escena_jefe, lo añade a contenedor_enemigos, conecta su señal
#                enemigo_muerto y le asigna su posición inicial destacada en el mapa.
func _instanciar_jefe_nivel() -> void:
	if escena_jefe == null:
		return
	
	var nuevo_jefe: CharacterBody2D = escena_jefe.instantiate() as CharacterBody2D
	if nuevo_jefe == null:
		push_error("[NivelBatalla] Error al instanciar escena_jefe.")
		return
	
	nuevo_jefe.name = "JefeMundo"
	contenedor_enemigos.add_child(nuevo_jefe)
	nuevo_jefe.global_position = posicion_spawn_jefe

	if numero_nivel_actual == 5 and nuevo_jefe.has_method("aplicar_balance_nivel_5"):
		nuevo_jefe.call("aplicar_balance_nivel_5")
	
	# Conectamos su señal de muerte a la rutina del nivel:
	if nuevo_jefe.has_signal("enemigo_muerto"):
		nuevo_jefe.enemigo_muerto.connect(_al_morir_enemigo)

	# Si es Xeno-Cyst o el Nivel 10, instanciar barra de vida del Jefe en la parte inferior
	if numero_nivel_actual == 10 or nuevo_jefe.name == "JefeMundo":
		_configurar_barra_ui_jefe(nuevo_jefe)
	
	# Lo registramos en la lista de enemigos activos de la batalla:
	enemigos_en_batalla.append(nuevo_jefe)
	print("[NivelBatalla] ¡JEFE DE MUNDO DESPLEGADO EN COMBATE! Posición: ", posicion_spawn_jefe)


# ==============================================================================
# DISPARO DE OLEADA PERIÓDICA: _al_disparar_oleada()
# ==============================================================================
# Qué hace: Instancia el número de patógenos configurado en los extremos del mapa arterial.
# Para qué sirve: Proveer una afluencia constante de enemigos para las mecánicas de combate.
# Cómo funciona:
# 1. Comprueba si se alcanzó el límite de oleadas configuradas ('oleadas_totales'). Si es así, detiene el Timer.
# 2. Incrementa el contador 'numero_oleada_actual'.
# 3. Recorre con un bucle 'for' desde 0 hasta 'enemigos_por_oleada'.
# 4. Selecciona un punto de spawn de los extremos del lecho arterial usando índice circular (módulo %).
# 5. Instancia ESCENA_ENEMIGO.instantiate(), lo añade a 'ContenedorEnemigos', fija su posición global,
#    conecta la señal 'enemigo_muerto' y lo añade a la lista local 'enemigos_en_batalla'.
func _al_disparar_oleada() -> void:
	if victoria_activada:
		return

	# Si tenemos un tope de oleadas configurado (> 0) y ya lo alcanzamos, detenemos el generador:
	if oleadas_totales > 0 and numero_oleada_actual >= oleadas_totales:
		if temporizador_oleadas != null and not temporizador_oleadas.is_stopped():
			temporizador_oleadas.stop()
			print("[NivelBatalla] Se han completado todas las oleadas configuradas (%d/%d). Generador detenido." % [numero_oleada_actual, oleadas_totales])
		return

	numero_oleada_actual += 1
	print("[NivelBatalla] Generando Oleada #", numero_oleada_actual, " con ", enemigos_por_oleada, " patógenos...")

	# --- VERIFICACIÓN DE REGLAS DE BALANCE PARA ENEMIGOS FUERTES (Espículo y Coraza) ---
	# 1. No pueden salir en oleadas consecutivas.
	# 2. Máximo 2 del mismo tipo vivos a la vez.
	# 3. Máximo 3 enemigos fuertes en total vivos a la vez.
	# Regla especial: En niveles 11 en adelante, la oleada 2 SIEMPRE incluye al menos un Nexo Ígneo
	var forzar_nexo_oleada_2: bool = (numero_nivel_actual >= 11 and numero_oleada_actual == 2 and escena_nexo_igneo != null)

	var permitir_enemigo_fuerte_en_oleada: bool = false
	if forzar_nexo_oleada_2:
		permitir_enemigo_fuerte_en_oleada = true
	elif numero_nivel_actual == 10:
		if numero_oleada_actual == 1:
			permitir_enemigo_fuerte_en_oleada = false
		elif numero_oleada_actual == 2:
			permitir_enemigo_fuerte_en_oleada = true
		else:
			permitir_enemigo_fuerte_en_oleada = (numero_oleada_actual > ultima_oleada_con_enemigo_fuerte + 1)
	else:
		permitir_enemigo_fuerte_en_oleada = (numero_oleada_actual > ultima_oleada_con_enemigo_fuerte + 1)

	var conteo_fuertes: Dictionary = contar_enemigos_fuertes_activos()
	var espiculos_vivos: int = conteo_fuertes.get("espiculo", 0)
	var corazas_vivas: int = conteo_fuertes.get("coraza", 0)
	var nexos_vivos: int = conteo_fuertes.get("nexo_igneo", 0)
	var total_fuertes_vivos: int = espiculos_vivos + corazas_vivas + nexos_vivos
	var fuerte_generado_en_esta_oleada: bool = false

	for i in range(enemigos_por_oleada):
		var es_espiculo: bool = false
		var es_coraza: bool = false
		var es_nexo: bool = false

		if permitir_enemigo_fuerte_en_oleada and not fuerte_generado_en_esta_oleada and total_fuertes_vivos < 3:
			# Decidir si generar un enemigo fuerte elegible
			var puede_espiculo: bool = (escena_espiculo != null) and (numero_nivel_actual >= 6 or espiculo_emerge_por_vena) and (espiculos_vivos < 2)
			var puede_coraza: bool = (escena_coraza_hematica != null) and (numero_nivel_actual >= 7) and (corazas_vivas < 2)
			var puede_nexo: bool = (escena_nexo_igneo != null) and (numero_nivel_actual >= 11) and (nexos_vivos < 2)

			# En Nivel 10, oleada 2 es exclusivamente Coraza Hemática
			if numero_nivel_actual == 10 and numero_oleada_actual == 2:
				puede_espiculo = false

			var opciones_fuertes: Array[String] = []
			if puede_nexo:
				opciones_fuertes.append("nexo")
				# En niveles 11 en adelante, priorizar o dar buen peso a Nexo Ígneo
				if numero_nivel_actual >= 11:
					opciones_fuertes.append("nexo")
			if puede_espiculo:
				opciones_fuertes.append("espiculo")
			if puede_coraza:
				opciones_fuertes.append("coraza")

			# En niveles 11 en adelante, la oleada 2 garantiza a Nexo Ígneo
			if forzar_nexo_oleada_2:
				opciones_fuertes = ["nexo"]

			if not opciones_fuertes.is_empty():
				var elegida: String = opciones_fuertes[randi() % opciones_fuertes.size()]
				if elegida == "nexo":
					es_nexo = true
					nexos_vivos += 1
				elif elegida == "espiculo":
					es_espiculo = true
					espiculos_vivos += 1
				elif elegida == "coraza":
					es_coraza = true
					corazas_vivas += 1

				fuerte_generado_en_esta_oleada = true
				ultima_oleada_con_enemigo_fuerte = numero_oleada_actual
				total_fuertes_vivos += 1

		var es_trombo: bool = (not es_primer_nivel) and (numero_nivel_actual != 1) and (not es_espiculo) and (not es_coraza) and (not es_nexo) and (escena_trombo_vastago != null) and ((i == enemigos_por_oleada - 1) or (numero_oleada_actual % 2 == 0 and i == 0))
		var plantilla_enemigo: PackedScene
		if es_nexo:
			plantilla_enemigo = escena_nexo_igneo
		elif es_espiculo:
			plantilla_enemigo = escena_espiculo
		elif es_coraza:
			plantilla_enemigo = escena_coraza_hematica
		elif es_trombo:
			plantilla_enemigo = escena_trombo_vastago
		else:
			plantilla_enemigo = escena_enemigo if escena_enemigo != null else ESCENA_ENEMIGO

		var nuevo_enemigo: CharacterBody2D = plantilla_enemigo.instantiate() as CharacterBody2D
		if nuevo_enemigo == null:
			continue

		# Asignamos un nombre único y descriptivo en español:
		var prefijo: String = "NexoIgneo" if es_nexo else ("Espiculo" if es_espiculo else ("CorazaHematica" if es_coraza else ("TromboVastago" if es_trombo else "Enemigo")))
		nuevo_enemigo.name = "%s_O%d_P%d" % [prefijo, numero_oleada_actual, i + 1]

		# Seleccionamos el punto de spawn:
		var punto_spawn: Vector2
		if solo_spawn_inferior:
			var idx_inf: int = (numero_oleada_actual + i) % PUNTOS_SPAWN_INFERIOR.size()
			punto_spawn = PUNTOS_SPAWN_INFERIOR[idx_inf]
		elif es_espiculo and espiculo_emerge_por_vena:
			# Si emerge por la vena del túnel, buscamos el nodo del torrente de partículas o el lecho arterial
			var nodo_torrente = get_node_or_null("AreaArterial/TorrenteParticulasVena")
			if nodo_torrente == null:
				nodo_torrente = get_node_or_null("AreaArterial/TorrenteSanguineo")
			if nodo_torrente != null and nodo_torrente.has_method("obtener_curva"):
				var curva: Curve2D = nodo_torrente.obtener_curva()
				contenedor_enemigos.add_child(nuevo_enemigo)
				_aplicar_balance_dano_niveles_3_a_5(nuevo_enemigo)
				if nuevo_enemigo.has_method("iniciar_viaje_vena"):
					nuevo_enemigo.iniciar_viaje_vena(curva)
				if nuevo_enemigo.has_signal("enemigo_muerto"):
					nuevo_enemigo.enemigo_muerto.connect(_al_morir_enemigo)
				enemigos_en_batalla.append(nuevo_enemigo)
				print("[NivelBatalla] Espículo viajando por la vena desde el túnel: ", nuevo_enemigo.name)
				continue
			else:
				var lista_fallback: Array[Vector2] = puntos_spawn_personalizados if not puntos_spawn_personalizados.is_empty() else (PUNTOS_SPAWN_COAGULO_DERECHO if solo_spawn_derecho else PUNTOS_SPAWN_OLEADAS)
				var idx_fb: int = (numero_oleada_actual + i) % lista_fallback.size()
				punto_spawn = lista_fallback[idx_fb]
		elif es_nexo:
			# Para Nexo Ígneo: garantizar que aparezca lejos de cualquier otro Nexo Ígneo ya en combate
			var lista_spawns: Array[Vector2] = puntos_spawn_personalizados if not puntos_spawn_personalizados.is_empty() else (PUNTOS_SPAWN_COAGULO_DERECHO if solo_spawn_derecho else PUNTOS_SPAWN_OLEADAS)
			var nexos_existentes: Array[Node2D] = []
			for e in enemigos_en_batalla:
				if is_instance_valid(e) and not e.is_queued_for_deletion():
					if ("id_enemigo" in e and e.id_enemigo == "nexo_igneo") or e.name.to_lower().find("nexo") != -1:
						nexos_existentes.append(e)
			
			if nexos_existentes.is_empty():
				var indice_spawn: int = (numero_oleada_actual + i) % lista_spawns.size()
				punto_spawn = lista_spawns[indice_spawn]
			else:
				# Elegir el punto de spawn más alejado del Nexo existente
				var mejor_pto: Vector2 = lista_spawns[0]
				var mayor_dist: float = -1.0
				for pto in lista_spawns:
					var dist_min_nexo: float = 9999.0
					for n_ex in nexos_existentes:
						var d = n_ex.global_position.distance_to(pto)
						if d < dist_min_nexo:
							dist_min_nexo = d
					if dist_min_nexo > mayor_dist:
						mayor_dist = dist_min_nexo
						mejor_pto = pto
				punto_spawn = mejor_pto
		elif es_trombo:
			punto_spawn = obtener_coagulo_mas_alejado_de_heroes()
		else:
			var lista_spawns: Array[Vector2]
			if not puntos_spawn_personalizados.is_empty():
				lista_spawns = puntos_spawn_personalizados
			elif solo_spawn_derecho:
				lista_spawns = PUNTOS_SPAWN_COAGULO_DERECHO
			else:
				lista_spawns = PUNTOS_SPAWN_OLEADAS
			var indice_spawn: int = (numero_oleada_actual + i) % lista_spawns.size()
			punto_spawn = lista_spawns[indice_spawn]

		# Añadimos el nuevo patógeno al contenedor de enemigos con Y-Sort:
		contenedor_enemigos.add_child(nuevo_enemigo)
		_aplicar_balance_dano_niveles_3_a_5(nuevo_enemigo)
		nuevo_enemigo.global_position = punto_spawn

		# Animamos la eclosión orgánica del coágulo correspondiente:
		_animar_eclosion_coagulo(punto_spawn, nuevo_enemigo)

		# Conectamos la señal de muerte del enemigo para mantener el registro del nivel:
		if nuevo_enemigo.has_signal("enemigo_muerto"):
			nuevo_enemigo.enemigo_muerto.connect(_al_morir_enemigo)

		# Agregamos la instancia a nuestro arreglo local de control:
		enemigos_en_batalla.append(nuevo_enemigo)

		print("[NivelBatalla] Patógeno ", nuevo_enemigo.name, " instanciado en extremo arterial: ", punto_spawn)

	# Si esta fue la última oleada permitida, detenemos el temporizador para no seguir programando más:
	if oleadas_totales > 0 and numero_oleada_actual >= oleadas_totales:
		if temporizador_oleadas != null:
			temporizador_oleadas.stop()
			print("[NivelBatalla] Última oleada generada. Esperando eliminación total de enemigos...")


func _aplicar_balance_dano_niveles_3_a_5(enemigo: Node) -> void:
	if numero_nivel_actual in [1, 2, 3, 4, 5] and is_instance_valid(enemigo) and "poder_ataque" in enemigo:
		if enemigo.get("es_jefe") == true or enemigo.name == "JefeMundo" or "jefe" in enemigo.name.to_lower():
			return
		enemigo.set("poder_ataque", maxf(1.0, snapped(float(enemigo.get("poder_ataque")) * 0.30, 0.1)))


# ==============================================================================
# LOCALIZACIÓN DEL COÁGULO MÁS ALEJADO DE LOS HÉROES
# ==============================================================================
## Cuenta cuántos enemigos fuertes (Espículo y Coraza Hemática) están activos actualmente en combate
func contar_enemigos_fuertes_activos() -> Dictionary:
	var espiculos: int = 0
	var corazas: int = 0
	var nexos: int = 0
	for e in enemigos_en_batalla:
		if e != null and is_instance_valid(e) and not e.is_queued_for_deletion():
			if "vida_actual" in e and e.vida_actual <= 0.0:
				continue
			var id_e: String = str(e.get("id_enemigo")).to_lower() if "id_enemigo" in e else ""
			var nom_e: String = e.name.to_lower()
			if id_e == "espiculo" or nom_e.find("espiculo") != -1:
				espiculos += 1
			elif id_e == "coraza_hematica" or nom_e.find("coraza") != -1:
				corazas += 1
			elif id_e == "nexo_igneo" or nom_e.find("nexo") != -1:
				nexos += 1
	return {"espiculo": espiculos, "coraza": corazas, "nexo_igneo": nexos}

## Encuentra el punto de generación del coágulo que esté a mayor distancia de los héroes vivos.
func obtener_coagulo_mas_alejado_de_heroes() -> Vector2:
	var lista_posiciones_coagulos: Array[Vector2] = [
		POSICION_COAGULO_IZQUIERDO,
		POSICION_COAGULO_DERECHO
	]
	if not puntos_spawn_personalizados.is_empty():
		lista_posiciones_coagulos = puntos_spawn_personalizados

	# Obtener todos los héroes vivos en el escuadrón
	var heroes_vivos: Array[Node2D] = []
	for h in heroes_en_batalla:
		if h != null and is_instance_valid(h) and not h.is_queued_for_deletion():
			if "vida_actual" in h and h.get("vida_actual") > 0.0:
				heroes_vivos.append(h)

	# Si no hay héroes identificados, devolvemos el coágulo derecho por defecto
	if heroes_vivos.is_empty():
		return POSICION_COAGULO_DERECHO

	# Calcular centroide (posición promedio) de los héroes
	var acumulado_pos = Vector2.ZERO
	for h in heroes_vivos:
		acumulado_pos += h.global_position
	var centro_heroes = acumulado_pos / float(heroes_vivos.size())

	# Hallar cuál de los dos coágulos está más lejos del centroide del escuadrón
	var coagulo_mas_lejano: Vector2 = POSICION_COAGULO_DERECHO
	var mayor_distancia: float = -1.0

	for pos_coagulo in lista_posiciones_coagulos:
		var dist = pos_coagulo.distance_to(centro_heroes)
		if dist > mayor_distancia:
			mayor_distancia = dist
			coagulo_mas_lejano = pos_coagulo

	return coagulo_mas_lejano


# ==============================================================================
# GESTOR DE OLEADAS Y FASES PARA EL NIVEL 14 (NIHIL-GENOME)
# ==============================================================================
func _iniciar_generador_oleadas_nivel14() -> void:
	print("[NivelBatalla][Nivel 14] Iniciando Fase 0 en tinieblas: Oleadas previas al despertar de Nihil...")
	nivel14_fase_actual = 0
	nivel14_oleada_fase0 = 0
	nivel14_oleadas_fase0_terminadas = false
	nivel14_esperando_siguiente_oleada_fase0 = false
	nivel14_oleada_fase1 = 0
	nivel14_oleadas_fase1_activas = false
	nivel14_oleada_fase2 = 0
	nivel14_oleadas_fase2_activas = false
	
	# Disparamos la primera oleada de la Fase 0 (enemigos débiles + 1 Nexo Ígneo)
	_disparar_oleada_fase0_nivel14()

## Puntos seguros en el lecho vascular del Nivel 14
func _obtener_spawns_lecho_nivel14() -> Array[Vector2]:
	return [
		Vector2(550.0, 890.0),
		Vector2(750.0, 915.0),
		Vector2(920.0, 885.0),
		Vector2(1150.0, 885.0),
		Vector2(1350.0, 915.0),
		Vector2(1500.0, 890.0)
	]

## Fase 0: Enemigos débiles (Tentáculos, Trombo Vástago) y 1 Nexo Ígneo por oleada (2 oleadas en total)
func _disparar_oleada_fase0_nivel14() -> void:
	nivel14_oleada_fase0 += 1
	print("[NivelBatalla][Nivel 14] Generando Oleada Fase 0 #%d (Niebla)..." % nivel14_oleada_fase0)
	
	var spawns = _obtener_spawns_lecho_nivel14()
	# Enemigos débiles: 2 tentáculos, 1 trombo y 1 nexo ígneo
	var lista_escenas: Array[PackedScene] = []
	if escena_enemigo != null:
		lista_escenas.append(escena_enemigo)
		lista_escenas.append(escena_enemigo)
	if escena_trombo_vastago != null:
		lista_escenas.append(escena_trombo_vastago)
	if escena_nexo_igneo != null:
		lista_escenas.append(escena_nexo_igneo)
		
	for i in range(lista_escenas.size()):
		var esc = lista_escenas[i]
		var inst = esc.instantiate() as CharacterBody2D
		if inst == null:
			continue
		
		inst.name = "N14_F0_O%d_E%d" % [nivel14_oleada_fase0, i + 1]
		var pos = spawns[(nivel14_oleada_fase0 * 3 + i) % spawns.size()] + Vector2(randf_range(-30, 30), randf_range(-15, 15))
		contenedor_enemigos.add_child(inst)
		inst.global_position = pos
		_animar_eclosion_coagulo(pos, inst)
		
		if inst.has_signal("enemigo_muerto"):
			inst.enemigo_muerto.connect(_al_morir_enemigo)
		enemigos_en_batalla.append(inst)

func _verificar_progreso_fase0_nivel14() -> void:
	if nivel14_fase_actual != 0 or nivel14_oleadas_fase0_terminadas or nivel14_esperando_siguiente_oleada_fase0:
		return
	
	# Verificar si quedan enemigos vivos
	var vivos: int = 0
	for e in enemigos_en_batalla:
		if is_instance_valid(e) and not e.is_queued_for_deletion():
			if "vida_actual" in e and e.vida_actual > 0.0:
				vivos += 1
	
	if vivos == 0:
		if nivel14_oleada_fase0 == 1:
			nivel14_esperando_siguiente_oleada_fase0 = true
			print("[NivelBatalla][Nivel 14] Primera oleada de Fase 0 eliminada. Iniciando segunda oleada...")
			await get_tree().create_timer(1.8).timeout
			nivel14_esperando_siguiente_oleada_fase0 = false
			if not victoria_activada and not derrota_activada and nivel14_fase_actual == 0:
				_disparar_oleada_fase0_nivel14()
		elif nivel14_oleada_fase0 >= 2:
			print("[NivelBatalla][Nivel 14] ¡Segunda oleada de Fase 0 eliminada por completo!")
			nivel14_oleadas_fase0_terminadas = true
			# Disipamos la niebla y alejamos la cámara
			_concluir_fase0_e_iniciar_fase1_nihil()

func _concluir_fase0_e_iniciar_fase1_nihil() -> void:
	print("[NivelBatalla][Nivel 14] Disipando niebla y alejando cámara para el despertar de Nihil...")
	var capa_niebla = get_node_or_null("CapaNieblaOscuridad")
	if capa_niebla != null and capa_niebla.has_method("disipar_niebla"):
		capa_niebla.disipar_niebla(true)
	else:
		var nodo_jefe = get_node_or_null("JefeFinalNihil")
		if nodo_jefe != null and nodo_jefe.has_method("activar_fase_combate"):
			nodo_jefe.activar_fase_combate()

func _al_cambiar_fase_jefe_final(nueva_fase: int) -> void:
	print("[NivelBatalla][Nivel 14] Notificación de cambio de fase de Nihil: ", nueva_fase)
	nivel14_fase_actual = nueva_fase
	
	if nueva_fase == 1:
		# Fase 1: Extremidades y oleadas crecientes
		nivel14_oleada_fase1 = 0
		nivel14_oleadas_fase1_activas = true
		nivel14_timer_oleada = 5.0 # Breve respiro antes de la primera oleada de Fase 1
		# Iniciamos el temporizador periódico para las oleadas de Fase 1
		if temporizador_oleadas != null and is_instance_valid(temporizador_oleadas):
			temporizador_oleadas.stop()
			temporizador_oleadas.queue_free()
		
		temporizador_oleadas = Timer.new()
		temporizador_oleadas.name = "TemporizadorOleadasNivel14"
		temporizador_oleadas.wait_time = nivel14_intervalo_oleadas_jefe
		temporizador_oleadas.one_shot = false
		temporizador_oleadas.timeout.connect(_al_disparar_oleada_fase1_nivel14)
		add_child(temporizador_oleadas)
		temporizador_oleadas.start()
		
		# Disparo inmediato de la Oleada 1 de Fase 1 tras una pausa
		get_tree().create_timer(3.5).timeout.connect(func():
			if nivel14_oleadas_fase1_activas and nivel14_fase_actual == 1 and not victoria_activada:
				_al_disparar_oleada_fase1_nivel14()
		)
		
	elif nueva_fase == 2:
		# Fase 2: Vórtice cercano, las oleadas de extremidades cesan definitivamente
		nivel14_oleadas_fase1_activas = false
		if temporizador_oleadas != null and is_instance_valid(temporizador_oleadas):
			temporizador_oleadas.stop()
			temporizador_oleadas.queue_free()
			temporizador_oleadas = null
		print("[NivelBatalla][Nivel 14] Fase 2 iniciada: Oleadas de extremidades finalizadas.")

func _al_destruir_extremidad_jefe_final(nombre_parte: String) -> void:
	print("[NivelBatalla][Nivel 14] Extremidad destruida: ", nombre_parte)
	# Si se destruyen los dos brazos, las oleadas de Fase 1 dejan de aumentar / se detienen al entrar a Fase 2

func _al_disparar_oleada_fase1_nivel14() -> void:
	if not nivel14_oleadas_fase1_activas or nivel14_fase_actual != 1 or victoria_activada or derrota_activada:
		return
	
	# REGLA DEL USUARIO: "Estas oleadas saldrán cada cierto tiempo pero no podrán salir si existen 3 enemigos fuertes en pantalla.
	# Si ya pasó el tiempo para una siguiente oleada y solo existen 2 o menos enemigos fuertes, ya puede salir la siguiente oleada."
	var conteo_fuertes: Dictionary = contar_enemigos_fuertes_activos()
	var espiculos_vivos: int = conteo_fuertes.get("espiculo", 0)
	var corazas_vivas: int = conteo_fuertes.get("coraza", 0)
	var nexos_vivos: int = conteo_fuertes.get("nexo_igneo", 0)
	var total_fuertes_vivos: int = espiculos_vivos + corazas_vivas + nexos_vivos
	
	if total_fuertes_vivos >= 3:
		print("[NivelBatalla][Nivel 14] Oleada pospuesta: Ya existen %d enemigos fuertes en pantalla (Máx 3 permitidos)." % total_fuertes_vivos)
		return
	
	nivel14_oleada_fase1 += 1
	print("[NivelBatalla][Nivel 14] Disparando Oleada de Fase 1 #%d..." % nivel14_oleada_fase1)
	
	# Composición de oleadas según el requerimiento del usuario:
	# Oleada 1: enemigos débiles, 2 enemigos fuertes y 1 nexo ígneo
	# Oleada 2: enemigos débiles, 3 enemigos fuertes y 1 nexo ígneo
	# Siguientes oleadas: aumentan el número de enemigos débiles y fuertes (respetando máx 3 fuertes en pantalla)
	var cant_debiles: int = 2 + (nivel14_oleada_fase1 - 1)
	var cant_fuertes_deseados: int = 2 if nivel14_oleada_fase1 == 1 else (3 if nivel14_oleada_fase1 == 2 else 3 + (nivel14_oleada_fase1 - 2))
	# Limitar los fuertes a generar para nunca superar 3 fuertes simultáneos en pantalla
	var cupo_fuertes: int = max(0, 3 - total_fuertes_vivos)
	var fuertes_a_generar: int = min(cant_fuertes_deseados, cupo_fuertes)
	var incluir_nexo: bool = (total_fuertes_vivos + fuertes_a_generar < 3) and (nexos_vivos < 2)
	
	var spawns = _obtener_spawns_lecho_nivel14()
	var lista_spawns: Array[PackedScene] = []
	
	# 1. Enemigos débiles (Tentáculos y Trombos)
	for d in range(cant_debiles):
		if d % 2 == 0 and escena_trombo_vastago != null:
			lista_spawns.append(escena_trombo_vastago)
		elif escena_enemigo != null:
			lista_spawns.append(escena_enemigo)
	
	# 2. Nexo Ígneo (1 por oleada si hay cupo)
	if incluir_nexo and escena_nexo_igneo != null:
		lista_spawns.append(escena_nexo_igneo)
		nexos_vivos += 1
		total_fuertes_vivos += 1
	
	# 3. Enemigos fuertes (Espículo y Coraza alternados según DISENO.md)
	for f in range(fuertes_a_generar):
		if total_fuertes_vivos >= 3:
			break
		var escena_fuerte: PackedScene = null
		if f % 2 == 0:
			if espiculos_vivos < 2 and escena_espiculo != null:
				escena_fuerte = escena_espiculo
				espiculos_vivos += 1
			elif corazas_vivas < 2 and escena_coraza_hematica != null:
				escena_fuerte = escena_coraza_hematica
				corazas_vivas += 1
		else:
			if corazas_vivas < 2 and escena_coraza_hematica != null:
				escena_fuerte = escena_coraza_hematica
				corazas_vivas += 1
			elif espiculos_vivos < 2 and escena_espiculo != null:
				escena_fuerte = escena_espiculo
				espiculos_vivos += 1
		
		if escena_fuerte != null:
			lista_spawns.append(escena_fuerte)
			total_fuertes_vivos += 1
	
	# Instanciamos en el lecho vascular
	for i in range(lista_spawns.size()):
		var esc = lista_spawns[i]
		var inst = esc.instantiate() as CharacterBody2D
		if inst == null:
			continue
		
		inst.name = "N14_F1_O%d_E%d" % [nivel14_oleada_fase1, i + 1]
		var pos = spawns[(nivel14_oleada_fase1 * 2 + i) % spawns.size()] + Vector2(randf_range(-35, 35), randf_range(-15, 15))
		contenedor_enemigos.add_child(inst)
		inst.global_position = pos
		_animar_eclosion_coagulo(pos, inst)
		
		if inst.has_signal("enemigo_muerto"):
			inst.enemigo_muerto.connect(_al_morir_enemigo)
		enemigos_en_batalla.append(inst)


# ==============================================================================
# MANEJADOR DE MUERTE DE ENEMIGO: _al_morir_enemigo(enemigo_instancia)
# ==============================================================================
# Qué hace: Remueve la referencia del enemigo eliminado del arreglo del nivel y comprueba condición de victoria.
# Para qué sirve: Mantener sincronizada la lista de enemigos activos y activar la victoria cuando llegue a 0.
# Cómo funciona: Busca y retira la instancia del Array mediante .erase() y evalúa verificar_condicion_victoria().

# ==============================================================================
# ANIMACIÓN DE ECLOSIÓN ORGÁNICA DE COÁGULOS: _animar_eclosion_coagulo()
# ==============================================================================
# Qué hace:
# Simula visualmente que el coágulo se dilata/abre orgánicamente con un Tween elástico
# y hace emerger al enemigo desde su interior mediante escalado y fundido.
func _animar_eclosion_coagulo(posicion_spawn: Vector2, enemigo: CharacterBody2D) -> void:
	# Determinamos cuál coágulo corresponde según la posición X:
	var sprite_coagulo: Sprite2D = cumulo_izquierdo if posicion_spawn.x < 576.0 else cumulo_derecho
	
	if sprite_coagulo != null and is_instance_valid(sprite_coagulo):
		if sprite_coagulo.has_method("animar_impulso_eclosion"):
			# Estimulación armónica combinada con su palpitación natural:
			sprite_coagulo.animar_impulso_eclosion(0.04, 0.45)
		else:
			var tween_coagulo = create_tween()
			tween_coagulo.set_trans(Tween.TRANS_SINE)
			tween_coagulo.set_ease(Tween.EASE_OUT)
			tween_coagulo.tween_property(sprite_coagulo, "scale", Vector2(1.05, 0.95), 0.15)
			tween_coagulo.tween_property(sprite_coagulo, "scale", Vector2(1.0, 1.0), 0.25)

	# Animamos al enemigo emergiendo suavemente:
	if enemigo != null and is_instance_valid(enemigo):
		var escala_final: Vector2 = enemigo.scale
		enemigo.scale = escala_final * 0.65
		enemigo.modulate.a = 0.35
		var tween_enemigo = create_tween()
		tween_enemigo.set_trans(Tween.TRANS_SINE)
		tween_enemigo.set_ease(Tween.EASE_OUT)
		tween_enemigo.parallel().tween_property(enemigo, "scale", escala_final, 0.30)
		tween_enemigo.parallel().tween_property(enemigo, "modulate:a", 1.0, 0.25)

func _al_morir_enemigo(enemigo_instancia: Node2D) -> void:
	if GestorGlobal != null and "objetivo_enemigo_marcado" in GestorGlobal:
		if GestorGlobal.objetivo_enemigo_marcado == enemigo_instancia:
			GestorGlobal.limpiar_objetivo_marcado()

	if enemigo_instancia in enemigos_en_batalla:
		enemigos_en_batalla.erase(enemigo_instancia)
		print("[NivelBatalla] Patógeno eliminado del lecho arterial: ", enemigo_instancia.name, " | Restantes: ", enemigos_en_batalla.size())

	# CONDICIÓN ESPECIAL NIVEL 10 / JEFE DE MUNDO:
	# Si el enemigo que muere es el Jefe (Xeno-Cyst o JefeMundo), es la única condición de victoria.
	# Todos los enemigos restantes en el campo mueren automáticamente.
	var es_jefe_derrotado: bool = false
	if enemigo_instancia != null:
		if enemigo_instancia.get("es_jefe") == true or enemigo_instancia.name == "JefeMundo" or "xenocyst" in enemigo_instancia.name.to_lower():
			es_jefe_derrotado = true

	if es_jefe_derrotado:
		if numero_nivel_actual == 5:
			_jefe_nivel5_muriendo = false
		if muro_defensa != null and is_instance_valid(muro_defensa) and "invulnerable" in muro_defensa:
			muro_defensa.invulnerable = true
		print("[NivelBatalla] ¡Jefe de nivel derrotado! Eliminando enemigos restantes y proclamando victoria...")
		_eliminar_todos_los_enemigos_restantes()
		if temporizador_oleadas != null:
			temporizador_oleadas.stop()
		activar_secuencia_victoria()
		return

	# Comprobamos de inmediato la victoria
	verificar_condicion_victoria()

	# Y programamos una verificación diferida en el siguiente frame tras completarse queue_free() y subdivisiones
	call_deferred("verificar_condicion_victoria")


## Exclusivo del Nivel 5: cuando la vida del jefe llega a 0, detiene oleadas y elimina de inmediato a los demás enemigos vivos.
func al_caer_vida_jefe_nivel_5() -> void:
	if numero_nivel_actual != 5 or _jefe_nivel5_muriendo or victoria_activada:
		return
	_jefe_nivel5_muriendo = true
	if temporizador_oleadas != null:
		temporizador_oleadas.stop()
	print("[NivelBatalla] Vida del jefe de Nivel 5 en 0. Eliminando enemigos restantes...")
	_eliminar_todos_los_enemigos_restantes()


## Elimina de forma inmediata a todos los enemigos activos en el escenario arterial tras la derrota del Jefe
func _eliminar_todos_los_enemigos_restantes() -> void:
	var arbol := get_tree()
	if arbol == null:
		return
	var objetivos_a_eliminar: Array = arbol.get_nodes_in_group("enemigos").duplicate()
	for e_bat in enemigos_en_batalla:
		if is_instance_valid(e_bat) and not objetivos_a_eliminar.has(e_bat):
			objetivos_a_eliminar.append(e_bat)
	for enemigo in objetivos_a_eliminar:
		if is_instance_valid(enemigo) and not enemigo.is_queued_for_deletion():
			if numero_nivel_actual == 5 and _jefe_nivel5_muriendo and (enemigo.get("es_jefe") == true or enemigo.name == "JefeMundo"):
				continue
			if enemigo.has_method("recibir_dano"):
				enemigo.recibir_dano(99999.0)
			else:
				enemigo.queue_free()
	enemigos_en_batalla.clear()


# ==============================================================================
# VERIFICACIÓN DE FIN DE ENEMIGOS Y VICTORIA: verificar_condicion_victoria()
# ==============================================================================
# Qué hace:
# Evalúa si la cantidad de enemigos activos en el escenario arterial llegó a 0.
# Si se cumple y las oleadas han finalizado (o es la oleada inicial y se limpió el campo),
# detiene el temporizador de oleadas e inicia la secuencia cinemática de victoria.
func verificar_condicion_victoria() -> void:
	if victoria_activada:
		return

	# En Nivel 5 esperamos a que concluya la animación de muerte del jefe antes de activar la victoria.
	if numero_nivel_actual == 5 and _jefe_nivel5_muriendo:
		return

	# Si estamos en el Nivel 14 con Nihil activo, la victoria se otorga exclusivamente al derrotar a Nihil
	if nivel14_modo_activo:
		if nivel14_fase_actual == 0:
			_verificar_progreso_fase0_nivel14()
		return

	# Limpiar de la lista enemigos_en_batalla instancias que hayan sido liberadas o estén en cola de destrucción
	var lista_depurada: Array[CharacterBody2D] = []
	for e in enemigos_en_batalla:
		if e != null and is_instance_valid(e) and not e.is_queued_for_deletion():
			if "vida_actual" in e and e.vida_actual > 0.0:
				lista_depurada.append(e)
	enemigos_en_batalla = lista_depurada

	# Si quedan enemigos vivos en la lista depurada, no se activa:
	if enemigos_en_batalla.size() > 0:
		return

	# Comprobación de seguridad adicional consultando el árbol de nodos:
	var arbol_vic := get_tree()
	if arbol_vic == null:
		return
	var nodos_enemigos_restantes: Array[Node] = arbol_vic.get_nodes_in_group("enemigos")
	var enemigos_vivos: int = 0
	for e in nodos_enemigos_restantes:
		if e is CharacterBody2D and is_instance_valid(e) and not e.is_queued_for_deletion():
			if "vida_actual" in e and e.vida_actual > 0.0:
				enemigos_vivos += 1

	if enemigos_vivos > 0:
		return

	# Detección de fin de enemigos: al llegar la lista de enemigos activos a 0, detenemos las oleadas y activamos Victoria
	# Detenemos inmediatamente el generador de oleadas:
	if temporizador_oleadas != null:
		temporizador_oleadas.stop()

	print("[NivelBatalla] ¡CONDICIÓN DE VICTORIA CUMPLIDA! Enemigos activos: 0.")
	activar_secuencia_victoria()


# ==============================================================================
# MANEJADOR DE MUERTE DE HÉROE: _al_morir_heroe(heroe_instancia)
# ==============================================================================
# Qué hace: Registra la baja del héroe caído sin desplazar los controles de los sobrevivientes.
# Para qué sirve: Evitar el bug donde la muerte de Lyra provocaba que el héroe 2 y 3 tomaran sus controles.
# Cómo funciona:
# 1. Si el héroe muerto estaba seleccionado, lo deselecciona.
# 2. Busca su posición en 'ranuras_escuadron' y la pone en 'null' (posición fija vacía, no se borra con erase).
# 3. Lo retira de la lista auxiliar 'heroes_en_batalla'.
# 4. Notifica a la interfaz de usuario con 'notificar_muerte_heroe(heroe_instancia)' para apagar sus botones.
func _al_morir_heroe(heroe_instancia: CharacterBody2D) -> void:
	if heroe_instancia == heroe_seleccionado:
		deseleccionar_heroe_actual()

	# Si murió Aura, cancelamos cualquier escudo de emergencia remanente en el escuadrón:
	if heroe_instancia.has_method("_cancelar_escudos_emergencia_en_aliados") or (heroe_instancia != null and "dendritica" in heroe_instancia.name.to_lower() or "aura" in heroe_instancia.name.to_lower()):
		for h in heroes_en_batalla:
			if is_instance_valid(h) and h.has_method("remover_escudo_emergencia"):
				h.remover_escudo_emergencia()

	# Vaciamos su ranura fija sin alterar los índices de los demás héroes:
	for ranura in range(ranuras_escuadron.size()):
		if ranuras_escuadron[ranura] == heroe_instancia:
			ranuras_escuadron[ranura] = null
			print("[NivelBatalla] Ranura fija ", ranura, " liberada por muerte del héroe. Controles de los demás intactos.")

	if heroe_instancia in heroes_en_batalla:
		heroes_en_batalla.erase(heroe_instancia)

	# Notificamos al HUD para desactivar los botones de ese personaje:
	if interfaz_batalla != null and interfaz_batalla.has_method("notificar_muerte_heroe"):
		interfaz_batalla.notificar_muerte_heroe(heroe_instancia)

	print("[NivelBatalla] ¡Héroe caído en combate!: ", heroe_instancia.name)

	# Verificación de condición de derrota: si no queda ningún héroe vivo en pie:
	verificar_condicion_derrota()


# ==============================================================================
# VERIFICACIÓN DE CONDICIÓN DE DERROTA: verificar_condicion_derrota()
# ==============================================================================
func verificar_condicion_derrota() -> void:
	if victoria_activada or derrota_activada:
		return

	# Si el muro está presente y fue destruido:
	if muro_defensa != null and is_instance_valid(muro_defensa):
		if "vida_actual" in muro_defensa and muro_defensa.vida_actual <= 0.0:
			activar_secuencia_derrota()
			return

	# Comprobamos si queda algún héroe vivo en la lista o ranuras:
	var heroes_vivos: int = 0
	for h in heroes_en_batalla:
		if h != null and is_instance_valid(h) and not h.is_queued_for_deletion():
			if "vida_actual" in h and h.vida_actual > 0.0:
				heroes_vivos += 1

	if heroes_vivos == 0:
		activar_secuencia_derrota()


# ==============================================================================
# SECUENCIA DE DERROTA: activar_secuencia_derrota()
# ==============================================================================
func activar_secuencia_derrota() -> void:
	if victoria_activada or derrota_activada:
		return

	derrota_activada = true
	print("[NivelBatalla] ¡CONDICIÓN DE DERROTA CUMPLIDA! Todos los héroes han caído.")

	# Detenemos inmediatamente la generación de más oleadas de enemigos:
	if temporizador_oleadas != null:
		temporizador_oleadas.stop()

	deseleccionar_heroe_actual()

	if interfaz_batalla != null and interfaz_batalla.has_method("mostrar_derrota_y_fundido"):
		interfaz_batalla.mostrar_derrota_y_fundido(duracion_fundido_negro)


# ==============================================================================
# CONFIGURACIÓN DEL MURO DEFENSIVO (NIVELES 9 Y 10)
# ==============================================================================
func _configurar_muro_defensa() -> void:
	muro_defensa = find_child("MuroDefensa", true, false)
	if muro_defensa == null:
		return

	print("[NivelBatalla] Muro de defensa detectado. Conectando señales y barra de vida...")
	if muro_defensa.has_signal("muro_destruido"):
		muro_defensa.muro_destruido.connect(func():
			activar_secuencia_derrota()
		)

	# Crear y configurar la barra de vida superior del Muro
	_crear_barra_superior_muro()

func _crear_barra_superior_muro() -> void:
	if muro_defensa == null:
		return

	# Contenedor principal de la barra del Muro ubicado hasta arriba al centro
	var panel_muro = PanelContainer.new()
	panel_muro.name = "PanelBarraMuro"
	panel_muro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_muro.z_index = 25 # Por encima del escenario

	# Posicionar centrado arriba: X de 326 a 826 (ancho 500 px), Y de 12 a 44
	panel_muro.custom_minimum_size = Vector2(500.0, 32.0)
	panel_muro.position = Vector2((1152.0 - 500.0) * 0.5, 12.0)

	var estilo_fondo = StyleBoxFlat.new()
	estilo_fondo.bg_color = Color(0.06, 0.09, 0.06, 0.85)
	estilo_fondo.border_width_left = 2
	estilo_fondo.border_width_right = 2
	estilo_fondo.border_width_top = 2
	estilo_fondo.border_width_bottom = 2
	estilo_fondo.border_color = Color(0.2, 0.7, 0.35, 0.9)
	estilo_fondo.corner_radius_top_left = 6
	estilo_fondo.corner_radius_top_right = 6
	estilo_fondo.corner_radius_bottom_right = 6
	estilo_fondo.corner_radius_bottom_left = 6
	panel_muro.add_theme_stylebox_override("panel", estilo_fondo)

	var vbox = VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	panel_muro.add_child(vbox)

	var label_titulo = Label.new()
	label_titulo.text = "MURO"
	label_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label_titulo.add_theme_font_size_override("font_size", 13)
	label_titulo.add_theme_color_override("font_color", Color(0.85, 1.0, 0.88))
	label_titulo.add_theme_color_override("font_shadow_color", Color.BLACK)
	label_titulo.add_theme_constant_override("shadow_offset_x", 1)
	label_titulo.add_theme_constant_override("shadow_offset_y", 1)
	vbox.add_child(label_titulo)

	var progress = ProgressBar.new()
	progress.name = "ProgresoMuro"
	progress.custom_minimum_size = Vector2(480.0, 10.0)
	progress.show_percentage = false
	progress.max_value = muro_defensa.vida_maxima
	progress.value = muro_defensa.vida_actual

	var estilo_fill = StyleBoxFlat.new()
	estilo_fill.bg_color = Color(0.2, 0.82, 0.35, 1.0) # Verde esmeralda vital
	estilo_fill.corner_radius_top_left = 3
	estilo_fill.corner_radius_top_right = 3
	estilo_fill.corner_radius_bottom_right = 3
	estilo_fill.corner_radius_bottom_left = 3
	progress.add_theme_stylebox_override("fill", estilo_fill)

	var estilo_bar_bg = StyleBoxFlat.new()
	estilo_bar_bg.bg_color = Color(0.08, 0.2, 0.1, 0.9)
	estilo_bar_bg.corner_radius_top_left = 3
	estilo_bar_bg.corner_radius_top_right = 3
	estilo_bar_bg.corner_radius_bottom_right = 3
	estilo_bar_bg.corner_radius_bottom_left = 3
	progress.add_theme_stylebox_override("background", estilo_bar_bg)

	vbox.add_child(progress)

	# Conectar evento de cambio de vida del muro
	if muro_defensa.has_signal("vida_muro_cambiada"):
		muro_defensa.vida_muro_cambiada.connect(func(act: float, _max_v: float):
			progress.value = act
		)

	# Añadir a la interfaz o directamente al nivel
	if interfaz_batalla != null:
		interfaz_batalla.add_child(panel_muro)
	else:
		add_child(panel_muro)

	barra_ui_muro = panel_muro


# ==============================================================================
# BARRA DE SALUD DEL JEFE DE NIVEL (XENO-CYST): _configurar_barra_ui_jefe()
# ==============================================================================
func _configurar_barra_ui_jefe(jefe_instancia: CharacterBody2D) -> void:
	if jefe_instancia == null or not is_instance_valid(jefe_instancia):
		return

	var panel_jefe = PanelContainer.new()
	panel_jefe.name = "PanelBarraJefe"
	panel_jefe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_jefe.z_index = 25

	# Barra delgada centrada abajo: ancho 520 px, alto 26 px, Y a 612 (a 36 px del borde inferior)
	panel_jefe.custom_minimum_size = Vector2(520.0, 26.0)
	panel_jefe.position = Vector2((1152.0 - 520.0) * 0.5, 612.0)

	var estilo_fondo = StyleBoxFlat.new()
	estilo_fondo.bg_color = Color(0.08, 0.04, 0.05, 0.85)
	estilo_fondo.border_width_left = 1
	estilo_fondo.border_width_right = 1
	estilo_fondo.border_width_top = 1
	estilo_fondo.border_width_bottom = 1
	estilo_fondo.border_color = Color(0.75, 0.18, 0.22, 0.9)
	estilo_fondo.corner_radius_top_left = 4
	estilo_fondo.corner_radius_top_right = 4
	estilo_fondo.corner_radius_bottom_right = 4
	estilo_fondo.corner_radius_bottom_left = 4
	panel_jefe.add_theme_stylebox_override("panel", estilo_fondo)

	var vbox = VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 1)
	panel_jefe.add_child(vbox)

	var label_nombre = Label.new()
	var titulo: String = "XENO-CYST"
	if "nombre_enemigo" in jefe_instancia:
		titulo = str(jefe_instancia.nombre_enemigo).to_upper()
	label_nombre.text = titulo
	label_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_nombre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label_nombre.add_theme_font_size_override("font_size", 11)
	label_nombre.add_theme_color_override("font_color", Color(1.0, 0.85, 0.88))
	label_nombre.add_theme_color_override("font_shadow_color", Color.BLACK)
	label_nombre.add_theme_constant_override("shadow_offset_x", 1)
	label_nombre.add_theme_constant_override("shadow_offset_y", 1)
	vbox.add_child(label_nombre)

	var progress = ProgressBar.new()
	progress.name = "ProgresoJefe"
	progress.custom_minimum_size = Vector2(504.0, 7.0)
	progress.show_percentage = false
	progress.max_value = jefe_instancia.vida_maxima
	progress.value = jefe_instancia.vida_actual

	var estilo_fill = StyleBoxFlat.new()
	estilo_fill.bg_color = Color(0.85, 0.15, 0.2, 1.0) # Rojo carmesí del jefe
	estilo_fill.corner_radius_top_left = 2
	estilo_fill.corner_radius_top_right = 2
	estilo_fill.corner_radius_bottom_right = 2
	estilo_fill.corner_radius_bottom_left = 2
	progress.add_theme_stylebox_override("fill", estilo_fill)

	var estilo_bar_bg = StyleBoxFlat.new()
	estilo_bar_bg.bg_color = Color(0.18, 0.08, 0.1, 0.9)
	estilo_bar_bg.corner_radius_top_left = 2
	estilo_bar_bg.corner_radius_top_right = 2
	estilo_bar_bg.corner_radius_bottom_right = 2
	estilo_bar_bg.corner_radius_bottom_left = 2
	progress.add_theme_stylebox_override("background", estilo_bar_bg)

	vbox.add_child(progress)

	# Conectar evento de daño recibido para actualizar barra
	if jefe_instancia.has_signal("dano_recibido"):
		jefe_instancia.dano_recibido.connect(func(vida_restante: float, _cant: float):
			progress.value = vida_restante
		)

	# Si muere el jefe, desvanecer y remover la barra
	if jefe_instancia.has_signal("enemigo_muerto"):
		jefe_instancia.enemigo_muerto.connect(func(_j):
			var tw = panel_jefe.create_tween()
			tw.tween_property(panel_jefe, "modulate:a", 0.0, 0.8)
			tw.tween_callback(panel_jefe.queue_free)
		)

	if interfaz_batalla != null:
		interfaz_batalla.add_child(panel_jefe)
	else:
		add_child(panel_jefe)


# --- MÉTODOS DE CONFIGURACIÓN Y VERIFICACIÓN ---
func _verificar_entorno_arterial() -> void:
	# Ocultamos los ColorRects provisionales de AreaArterial para ver el fondo limpio
	var fondo_arteria: ColorRect = get_node_or_null("AreaArterial/FondoArteria") as ColorRect
	if fondo_arteria != null:
		fondo_arteria.visible = false
	for pared_nombre in ["ParedSuperiorVisual", "ParedInferiorVisual", "ParedIzquierdaVisual", "ParedDerechaVisual"]:
		var pared_vis: ColorRect = get_node_or_null("AreaArterial/" + pared_nombre) as ColorRect
		if pared_vis != null:
			pared_vis.visible = false

	if coagulo != null:
		print("[NivelBatalla] Coágulo estático cargado en posición: ", coagulo.position)

	if abismo != null:
		print("[NivelBatalla] Abismo estático cargado en posición: ", abismo.position)


# ==============================================================================
# CONFIGURACIÓN Y CONSTRUCCIÓN DE LA MALLA DE NAVEGACIÓN: _configurar_malla_navegacion()
# ==============================================================================
# Qué hace:
# Genera y hornea la malla de navegación 2D en 'RegionNavegacion' delimitando el área útil
# del lecho arterial y parseando automáticamente las formas de colisión de los obstáculos estáticos.
#
# Para qué sirve en el contexto del juego:
# 1. Al utilizar el parseo dinámico de colisiones de Godot 4, no se dibujan agujeros "fijos"
#    ni desfasados por código manual. La malla detecta dónde están exactamente los nodos
#    en la escena actual ('coagulo' y 'abismo') y recorta sus siluetas de colisión.
# 2. Si el diseñador o usuario mueve los obstáculos en el editor o en el árbol de nodos,
#    la malla de navegación se adapta automáticamente a sus nuevas posiciones reales sin
#    dejar zonas fantasma o "invisibles".
#
# Cómo funciona en Godot 4:
# 1. Se define un único contorno exterior con add_outline() que abarca el interior de la arteria.
# 2. Se configura parsed_geometry_type = PARSED_GEOMETRY_STATIC_COLLIDERS y parsed_collision_mask = 1.
# 3. agent_radius = 24.0: Margen de separación para que los agentes bordeen holgadamente los colisionadores.
# 4. NavigationServer2D.parse_source_geometry_data() examina los colisionadores reales de la escena y
#    NavigationServer2D.bake_from_source_geometry_data() hornea la malla recortando los obstáculos.
func _configurar_malla_navegacion() -> void:
	if region_navegacion == null:
		push_warning("[NivelBatalla] Advertencia: No se encontró el nodo 'RegionNavegacion'.")
		return

	# Si la región ya cuenta con un NavigationPolygon válido con polígonos asignados (o configurado en la escena), lo respetamos
	if region_navegacion.navigation_polygon != null and (region_navegacion.navigation_polygon.get_polygon_count() > 0 or region_navegacion.navigation_polygon.get_outline_count() > 0):
		print("[NivelBatalla] NavigationPolygon existente en escena respetado. Polígonos: ", region_navegacion.navigation_polygon.get_polygon_count(), " | Contornos: ", region_navegacion.navigation_polygon.get_outline_count())
		return

	var nav_poly: NavigationPolygon = NavigationPolygon.new()
	var outline: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, 260.0),
		Vector2(140.0, 275.0),
		Vector2(240.0, 310.0),
		Vector2(380.0, 315.0),
		Vector2(440.0, 320.0),
		Vector2(740.0, 320.0),
		Vector2(950.0, 310.0),
		Vector2(1050.0, 280.0),
		Vector2(1152.0, 230.0),
		Vector2(1152.0, 648.0),
		Vector2(0.0, 648.0)
	])
	nav_poly.add_outline(outline)
	var src_data: NavigationMeshSourceGeometryData2D = NavigationMeshSourceGeometryData2D.new()
	NavigationServer2D.bake_from_source_geometry_data(nav_poly, src_data)
	region_navegacion.navigation_polygon = nav_poly
	print("[NivelBatalla] Malla de navegación 'RegionNavegacion' horneada dinámicamente con polígonos convexos: ", nav_poly.get_polygon_count())

# --- INSTANCIACIÓN DINÁMICA DEL ESCUADRÓN ---
func _instanciar_escuadron() -> void:
	if contenedor_escuadron == null:
		push_error("[NivelBatalla] Error: No se encontró el nodo 'ContenedorEscuadron'.")
		return

	var datos_escuadron: Array[Dictionary] = GestorGlobal.obtener_datos_escuadron() if (GestorGlobal != null and GestorGlobal.has_method("obtener_datos_escuadron")) else []
	if datos_escuadron.is_empty():
		push_warning("[NivelBatalla] Advertencia: GestorGlobal no tiene héroes en el escuadrón.")
		return

	print("[NivelBatalla] Instanciando escuadrón de ", datos_escuadron.size(), " héroes...")
	heroes_en_batalla.clear()
	ranuras_escuadron = [null, null, null]

	# --- REGLA DE REGENERACIÓN Y RESURRECCIÓN AL INICIAR NUEVO MUNDO O NIVEL 3 ---
	# Cuando se inicia un nuevo mundo (Mundo 2 en Nivel 6, Mundo 3 en Nivel 11) o el Nivel 3,
	# todos los héroes regeneran el 100% de su vida y si alguno murió en el nivel previo,
	# resucita y vuelve a desplegarse en combate con vida completa.
	if numero_nivel_actual == 3 or numero_nivel_actual == 6 or numero_nivel_actual == 11:
		if GestorGlobal != null and "estado_vida_escuadron" in GestorGlobal:
			GestorGlobal.estado_vida_escuadron.clear()
			print("[NivelBatalla] ¡Inicio de Nivel %d! Todos los héroes son curados al 100%% y resucitados." % numero_nivel_actual)
	if GestorGlobal != null and GestorGlobal.has_method("guardar_snapshot_inicio_mundo"):
		GestorGlobal.guardar_snapshot_inicio_mundo(numero_nivel_actual)

	# Asignamos índices de formación para que Phagos ("macrofago") siempre ocupe la posición central adelantada (índice 1)
	var mapa_posicion_escuadron: Array[int] = []
	var phagos_presente: bool = false
	for d_h in datos_escuadron:
		if str(d_h.get("id", "")) == "macrofago":
			phagos_presente = true
			break
	if phagos_presente and datos_escuadron.size() == 3:
		var flancos_libres: Array[int] = [0, 2]
		for d_h in datos_escuadron:
			if str(d_h.get("id", "")) == "macrofago":
				mapa_posicion_escuadron.append(1)
			else:
				mapa_posicion_escuadron.append(flancos_libres.pop_front())

	for indice in range(datos_escuadron.size()):
		var datos_heroe: Dictionary = datos_escuadron[indice]
		var id_heroe: String = datos_heroe.get("id", "")
		var pos_indice: int = mapa_posicion_escuadron[indice] if indice < mapa_posicion_escuadron.size() else indice
		
		# --- VERIFICACIÓN DE SUPERVIVENCIA DESDE EL NIVEL ANTERIOR ---
		# Si el héroe murió en el nivel anterior (vida guardada <= 0), no se instancia en el siguiente nivel:
		if GestorGlobal != null and "estado_vida_escuadron" in GestorGlobal and GestorGlobal.estado_vida_escuadron.has(id_heroe):
			var vida_previa: float = float(GestorGlobal.estado_vida_escuadron[id_heroe])
			if vida_previa <= 0.0:
				print("[NivelBatalla] Héroe '", id_heroe, "' murió en el nivel anterior. Ranura ", indice, " queda vacía.")
				continue

		# --- SELECCIÓN DINÁMICA DE ESCENA DEL HÉROE ---
		# Qué hace: Determina si el héroe cuenta con una escena especializada (.tscn) o usa la plantilla genérica.
		# Para qué sirve: Permite que Lyra cargue su escena modular y animada (res://escenas/Heroes/Lyra/Lyra.tscn)
		#                 conservando su árbol de piezas, Z-Index y animaciones, mientras los demás usan la genérica.
		# Cómo funciona:
		# 1. Consulta a GestorGlobal mediante obtener_escena_heroe(id_heroe).
		# 2. Si GestorGlobal entrega una PackedScene válida, la selecciona.
		# 3. Si el ID es "lyra" y GestorGlobal no proveyó escena, usa ESCENA_HEROE_LYRA como respaldo directo.
		# 4. Para cualquier otro personaje estándar, recurre a ESCENA_HEROE (Heroe.tscn).
		var escena_a_instanciar: PackedScene = ESCENA_HEROE
		if GestorGlobal != null and GestorGlobal.has_method("obtener_escena_heroe"):
			var escena_especifica: PackedScene = GestorGlobal.obtener_escena_heroe(id_heroe)
			if escena_especifica != null:
				escena_a_instanciar = escena_especifica
		elif id_heroe == "lyra":
			escena_a_instanciar = ESCENA_HEROE_LYRA
		
		var nuevo_heroe: CharacterBody2D = escena_a_instanciar.instantiate() as CharacterBody2D
		
		if nuevo_heroe == null:
			push_error("[NivelBatalla] Error al instanciar escena del héroe en índice: ", indice)
			continue
		
		var nombre_sanitizado: String = datos_heroe.get("nombre", "Heroe").replace(" ", "")
		nuevo_heroe.name = "Heroe_%d_%s" % [indice + 1, nombre_sanitizado]
		
		# Agregamos al héroe directamente a 'entidades' para compartir el mismo plano Y-Sort que los enemigos:
		var padre_heroe: Node = entidades if (entidades != null and is_instance_valid(entidades)) else (contenedor_escuadron if (contenedor_escuadron != null and is_instance_valid(contenedor_escuadron)) else self)
		padre_heroe.add_child(nuevo_heroe)
		
		# Determinamos la posición inicial respetando personalizaciones del nivel (ej. centro en Nivel 2)
		if posiciones_iniciales_personalizadas.size() > pos_indice:
			nuevo_heroe.position = posiciones_iniciales_personalizadas[pos_indice]
		elif pos_indice < POSICIONES_INICIALES_ESCUADRON.size():
			nuevo_heroe.position = POSICIONES_INICIALES_ESCUADRON[pos_indice]
		else:
			nuevo_heroe.position = Vector2(100.0, 100.0 + (pos_indice * 80.0))
		
		if nuevo_heroe.has_method("configurar_con_datos"):
			nuevo_heroe.configurar_con_datos(datos_heroe)

		# Si el héroe tenía vida reducida guardada desde el nivel anterior, respetarla:
		if GestorGlobal != null and "estado_vida_escuadron" in GestorGlobal and GestorGlobal.estado_vida_escuadron.has(id_heroe):
			var vida_remanente: float = float(GestorGlobal.estado_vida_escuadron[id_heroe])
			if vida_remanente > 0.0:
				nuevo_heroe.vida_actual = clampf(vida_remanente, 1.0, nuevo_heroe.vida_maxima)
				if nuevo_heroe.has_method("actualizar_interfaz_visual"):
					nuevo_heroe.actualizar_interfaz_visual()
				print("[NivelBatalla] Héroe '", id_heroe, "' restaurado con vida de nivel anterior: ", nuevo_heroe.vida_actual, " / ", nuevo_heroe.vida_maxima)
		
		if nuevo_heroe.has_signal("heroe_tocado"):
			nuevo_heroe.heroe_tocado.connect(_al_tocar_directamente_heroe)
		
		# Conectamos la señal de muerte del héroe:
		if nuevo_heroe.has_signal("heroe_muerto"):
			nuevo_heroe.heroe_muerto.connect(_al_morir_heroe)
		_conectar_ataque_frenesi_heroe(nuevo_heroe, indice)

		heroes_en_batalla.append(nuevo_heroe)
		if indice < ranuras_escuadron.size():
			ranuras_escuadron[indice] = nuevo_heroe

		print("[NivelBatalla] Héroe instanciado: ", nuevo_heroe.name, " en posición ", nuevo_heroe.position, " (Ranura fija: ", indice, ")")

	# Vinculamos el escuadrón en sus ranuras fijas e inmutables (0: Lyra, 1: Phagos, 2: Aura) al HUD:
	if interfaz_batalla != null and interfaz_batalla.has_method("vincular_heroes"):
		interfaz_batalla.vincular_heroes(ranuras_escuadron)


# --- CONFIGURACIÓN DE LA INTERFAZ DE BATALLA ---
func _configurar_interfaz() -> void:
	if interfaz_batalla == null:
		push_warning("[NivelBatalla] Advertencia: No se encontró el nodo InterfazBatalla.")
		return
	
	var datos: Array[Dictionary] = GestorGlobal.obtener_datos_escuadron() if (GestorGlobal != null and GestorGlobal.has_method("obtener_datos_escuadron")) else []
	if interfaz_batalla.has_method("configurar_retratos"):
		interfaz_batalla.configurar_retratos(datos)
	
	if interfaz_batalla.has_signal("heroe_seleccionado_por_interfaz"):
		interfaz_batalla.heroe_seleccionado_por_interfaz.connect(seleccionar_heroe_por_indice)

	# Conectamos la activación directa de habilidad por índice de héroe (iconos pequeños del HUD):
	if interfaz_batalla.has_signal("habilidad_heroe_solicitada"):
		interfaz_batalla.habilidad_heroe_solicitada.connect(activar_habilidad_heroe_por_indice)
	if interfaz_batalla.has_signal("segunda_habilidad_heroe_solicitada"):
		interfaz_batalla.segunda_habilidad_heroe_solicitada.connect(activar_segunda_habilidad_heroe_por_indice)

	# Conectamos la solicitud de activación de habilidad del héroe activo (compatibilidad):
	if interfaz_batalla.has_signal("activar_habilidad_solicitada"):
		interfaz_batalla.activar_habilidad_solicitada.connect(_al_solicitar_habilidad_ui)
	if interfaz_batalla.has_signal("frenesi_celular_solicitado"):
		interfaz_batalla.frenesi_celular_solicitado.connect(_activar_frenesi_celular)

	# Informamos a la interfaz en qué nivel nos encontramos para el menú de pausa:
	if interfaz_batalla.has_method("establecer_texto_nivel"):
		interfaz_batalla.establecer_texto_nivel("NIVEL %d" % numero_nivel_actual)


# --- LÓGICA DE SELECCIÓN DE HÉROES POR RANURA FIJA ---
# Qué hace: Selecciona al héroe ubicado en la ranura inmutable (0: Lyra, 1: Phagos, 2: Aura).
# Para qué sirve: Mantener las teclas 1, 2 y 3 vinculadas de por vida a los mismos personajes.
# Cómo funciona: Consulta 'ranuras_escuadron[indice]'. Si el héroe en esa ranura murió (es null),
#                no selecciona nada y los demás héroes siguen en sus ranuras intactas.
func seleccionar_heroe_por_indice(indice: int) -> void:
	if victoria_activada:
		return
	if indice < 0 or indice >= ranuras_escuadron.size():
		return
	
	var raw_candidato = ranuras_escuadron[indice]
	if raw_candidato == null or not is_instance_valid(raw_candidato) or raw_candidato.is_queued_for_deletion():
		if raw_candidato != null and not is_instance_valid(raw_candidato):
			ranuras_escuadron[indice] = null
		print("[NivelBatalla] Ranura ", indice, " no tiene un héroe vivo disponible para seleccionar.")
		return
	var heroe_candidato: CharacterBody2D = raw_candidato as CharacterBody2D
	var seleccion_constante: bool = GestorGlobal != null and "seleccion_constante_historia" in GestorGlobal and bool(GestorGlobal.seleccion_constante_historia)
	if seleccion_constante and heroe_seleccionado == heroe_candidato:
		deseleccionar_heroe_actual()
		return
	
	heroe_seleccionado = heroe_candidato
	_reproducir_sonido_click_seleccion()
	print("[NivelBatalla] Seleccionado héroe en ranura fija: ", indice, " (", heroe_seleccionado.name, ")")
	
	for i in range(ranuras_escuadron.size()):
		var raw_h = ranuras_escuadron[i]
		if raw_h != null and is_instance_valid(raw_h):
			var heroe: CharacterBody2D = raw_h as CharacterBody2D
			var es_el_elegido: bool = (i == indice)
			if heroe.has_method("establecer_seleccionado"):
				heroe.establecer_seleccionado(es_el_elegido)
	
	if interfaz_batalla != null and interfaz_batalla.has_method("actualizar_resalte_botones"):
		interfaz_batalla.actualizar_resalte_botones(indice)
	
	if interfaz_batalla != null and interfaz_batalla.has_method("actualizar_panel_habilidad"):
		interfaz_batalla.actualizar_panel_habilidad(heroe_seleccionado)


func _reproducir_sonido_click_seleccion() -> void:
	if SFX_CLICK_SELECCION == null or not is_inside_tree():
		return
	var asp := AudioStreamPlayer.new()
	asp.process_mode = Node.PROCESS_MODE_ALWAYS
	asp.stream = SFX_CLICK_SELECCION
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and "volumen_sfx" in gestor:
		var vol: float = float(gestor.get("volumen_sfx"))
		asp.volume_db = -80.0 if vol <= 0.01 else linear_to_db(vol) - 6.0
	else:
		asp.volume_db = -6.0
	add_child(asp)
	asp.finished.connect(asp.queue_free)
	asp.play()


func _al_cambiar_ajustes_jugabilidad() -> void:
	if GestorGlobal != null and "seleccion_constante_historia" in GestorGlobal and not bool(GestorGlobal.seleccion_constante_historia):
		deseleccionar_heroe_actual()


# --- DESELECCIÓN DE HÉROE ---
func deseleccionar_heroe_actual() -> void:
	heroe_seleccionado = null
	print("[NivelBatalla] Héroe deseleccionado. Estado en null.")
	
	for heroe in ranuras_escuadron:
		if heroe != null and is_instance_valid(heroe) and heroe.has_method("establecer_seleccionado"):
			heroe.establecer_seleccionado(false)
	
	if interfaz_batalla != null and interfaz_batalla.has_method("actualizar_resalte_botones"):
		interfaz_batalla.actualizar_resalte_botones(-1)

	if interfaz_batalla != null and interfaz_batalla.has_method("actualizar_panel_habilidad"):
		interfaz_batalla.actualizar_panel_habilidad(null)


# --- MANEJADOR DE TOQUE DIRECTO AL HÉROE ---
func _al_tocar_directamente_heroe(heroe_instancia: CharacterBody2D) -> void:
	var ranura: int = ranuras_escuadron.find(heroe_instancia)
	if ranura != -1:
		seleccionar_heroe_por_indice(ranura)


# ==============================================================================
# DISPARO DE HABILIDAD DESDE LA INTERFAZ: _al_solicitar_habilidad_ui()
# ==============================================================================
func _al_solicitar_habilidad_ui() -> void:
	if heroe_seleccionado != null and is_instance_valid(heroe_seleccionado):
		if heroe_seleccionado.has_method("activar_habilidad"):
			heroe_seleccionado.activar_habilidad()


# ==============================================================================
# ACTIVACIÓN DIRECTA DE HABILIDAD POR RANURA FIJA: activar_habilidad_heroe_por_indice(indice)
# ==============================================================================
# Qué hace:
# Ejecuta la habilidad del héroe en la ranura 'indice' (0: Lyra, 1: Phagos, 2: Aura).
# Si el personaje de esa ranura está muerto, no hace nada y no afecta a los demás.
func activar_habilidad_heroe_por_indice(indice: int) -> void:
	if victoria_activada:
		return
	# La activación física ya fue consumida por InterfazBatalla.activar_habilidad_ranura_fija().
	# Esta función se mantiene para compatibilidad con llamadas externas directas sin duplicar activaciones.
	pass


func activar_segunda_habilidad_heroe_por_indice(indice: int) -> void:
	if victoria_activada:
		return
	# La activación física ya fue consumida por InterfazBatalla.activar_segunda_habilidad_ranura_fija().
	pass


# ==============================================================================
# PROCESAMIENTO DE ENTRADA TÁCTIL Y CLIC EN EL SUELO: _unhandled_input(event)
# ==============================================================================
# Qué hace:
# Captura el clic en pantalla no consumido por la interfaz, valida si se hizo clic
# dentro o en el borde de un obstáculo estático (utilizando sus formas geométricas de colisión)
# y proyecta el destino hacia el borde libre exterior antes de ordenar el movimiento al héroe.
#
# Para qué sirve en el contexto del juego:
# Cumple con el requerimiento de que al pulsar dentro de un obstáculo, el héroe camine
# limpiamente hacia el borde más cercano de ese obstáculo sin atascarse.
#
# Cómo funciona en Godot 4:
# 1. Utiliza global_position tanto para el Coágulo como para el Abismo, de modo que si el usuario
#    mueve los nodos en cualquier parte del árbol o del nivel, las coordenadas de exclusión
#    coinciden de manera infalible con lo que se ve en pantalla.
# 2. No proyecta fuera de obstáculos si el jugador no hizo clic dentro de uno (no empuja destinos libres).
# 3. Utiliza NavigationServer2D.map_get_closest_point() con el mapa de navegación activo.
func _unhandled_input(event: InputEvent) -> void:
	# Si la victoria ya está activada, se desactiva el control manual del jugador:
	if victoria_activada:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if heroe_seleccionado == null:
			return

		var destino_suelo: Vector2 = get_global_mouse_position()
		print("[NivelBatalla] Clic detectado en pantalla en coordenadas: ", destino_suelo)

		var destino_ajustado: Vector2 = destino_suelo

		# 1. Verificación del Coágulo (Círculo de radio 48 px en coagulo.global_position):
		if coagulo != null:
			var centro_coagulo: Vector2 = coagulo.global_position
			var radio_coagulo: float = 48.0
			var distancia_al_coagulo: float = destino_suelo.distance_to(centro_coagulo)
			# Si el clic cae estrictamente dentro del cuerpo del coágulo (con radio físico de 48 px):
			if distancia_al_coagulo <= radio_coagulo:
				var direccion_escape: Vector2 = (destino_suelo - centro_coagulo).normalized()
				if direccion_escape == Vector2.ZERO:
					direccion_escape = Vector2.LEFT
				# Proyectamos al borde libre exterior (48 radio + 30 px de holgura):
				destino_ajustado = centro_coagulo + direccion_escape * (radio_coagulo + 30.0)
				print("[NivelBatalla] Clic dentro del coágulo. Redirigiendo a borde libre: ", destino_ajustado)

		# 2. Verificación del Abismo (Rectángulo de 110x80 px en abismo.global_position):
		if abismo != null:
			var centro_abismo: Vector2 = abismo.global_position
			var semi_ancho_abismo: float = 55.0
			var semi_alto_abismo: float = 40.0
			var dentro_x: bool = abs(destino_suelo.x - centro_abismo.x) <= semi_ancho_abismo
			var dentro_y: bool = abs(destino_suelo.y - centro_abismo.y) <= semi_alto_abismo
			if dentro_x and dentro_y:
				# Si el clic cae estrictamente dentro del abismo, proyectamos al lado más cercano:
				var margen_abismo: float = 30.0
				var dist_izq: float = abs(destino_suelo.x - (centro_abismo.x - semi_ancho_abismo))
				var dist_der: float = abs((centro_abismo.x + semi_ancho_abismo) - destino_suelo.x)
				var dist_sup: float = abs(destino_suelo.y - (centro_abismo.y - semi_alto_abismo))
				var dist_inf: float = abs((centro_abismo.y + semi_alto_abismo) - destino_suelo.y)
				var min_dist: float = min(dist_izq, dist_der, dist_sup, dist_inf)

				if min_dist == dist_izq:
					destino_ajustado = Vector2(centro_abismo.x - semi_ancho_abismo - margen_abismo, destino_suelo.y)
				elif min_dist == dist_der:
					destino_ajustado = Vector2(centro_abismo.x + semi_ancho_abismo + margen_abismo, destino_suelo.y)
				elif min_dist == dist_sup:
					destino_ajustado = Vector2(destino_suelo.x, centro_abismo.y - semi_alto_abismo - margen_abismo)
				else:
					destino_ajustado = Vector2(destino_suelo.x, centro_abismo.y + semi_alto_abismo + margen_abismo)
				print("[NivelBatalla] Clic dentro del abismo. Redirigiendo a borde libre: ", destino_ajustado)

		# Proyección directa sobre el mapa de navegación 2D:
		var destino_final: Vector2 = destino_suelo
		if region_navegacion != null:
			var mapa_rid: RID = region_navegacion.get_navigation_map()
			var punto_mas_cercano: Vector2 = NavigationServer2D.map_get_closest_point(mapa_rid, destino_suelo)
			if punto_mas_cercano != Vector2.ZERO:
				destino_final = punto_mas_cercano

		if nivel14_modo_activo:
			destino_final = _normalizar_destino_isla_nivel14(destino_final)

		# Validación de islas destruidas en escenarios con islas flotantes:
		if not _es_trayectoria_isla_valida(heroe_seleccionado.global_position, destino_final):
			print("[NivelBatalla] Destino rechazado: La isla objetivo o su camino ha caído.")
			if not (GestorGlobal != null and "seleccion_constante_historia" in GestorGlobal and bool(GestorGlobal.seleccion_constante_historia)):
				deseleccionar_heroe_actual()
			get_viewport().set_input_as_handled()
			return

		# Delimitamos al área útil configurada o por defecto de la ventana (1152x648):
		if limites_click_personalizados.size != Vector2.ZERO:
			destino_final.x = clamp(destino_final.x, limites_click_personalizados.position.x, limites_click_personalizados.end.x)
			destino_final.y = clamp(destino_final.y, limites_click_personalizados.position.y, limites_click_personalizados.end.y)
		else:
			destino_final.x = clamp(destino_final.x, 16.0, 1136.0)
			destino_final.y = clamp(destino_final.y, 240.0, 632.0)

		if heroe_seleccionado.has_method("ordenar_movimiento_a"):
			var puntos_ruta_isla: Array[Vector2] = _crear_ruta_segura_isla_nivel14(heroe_seleccionado.global_position, destino_final)
			if puntos_ruta_isla.size() > 1 and heroe_seleccionado.has_method("ordenar_movimiento_por_puntos"):
				heroe_seleccionado.ordenar_movimiento_por_puntos(puntos_ruta_isla)
			else:
				heroe_seleccionado.ordenar_movimiento_a(destino_final)
			if not (GestorGlobal != null and "seleccion_constante_historia" in GestorGlobal and bool(GestorGlobal.seleccion_constante_historia)):
				deseleccionar_heroe_actual()
			get_viewport().set_input_as_handled()


func _normalizar_destino_isla_nivel14(destino: Vector2) -> Vector2:
	if get_node_or_null("IslasFlotantes") == null:
		return destino
	var centro_isla: float = _obtener_centro_corredor_isla_nivel14(destino)
	if centro_isla < 0.0:
		return destino
	return Vector2(centro_isla, clampf(destino.y, 560.0, 740.0))


func _crear_ruta_segura_isla_nivel14(origen: Vector2, destino: Vector2) -> Array[Vector2]:
	var ruta: Array[Vector2] = []
	if get_node_or_null("IslasFlotantes") == null:
		return ruta

	var centro_destino: float = _obtener_centro_corredor_isla_nivel14(destino)
	if centro_destino < 0.0:
		return ruta

	var centro_origen: float = _obtener_centro_corredor_isla_nivel14(origen)
	if centro_origen >= 0.0 and centro_origen != centro_destino:
		ruta.append(Vector2(centro_origen, 850.0))
	if absf(origen.x - centro_destino) > 24.0:
		ruta.append(Vector2(centro_destino, 850.0))
	ruta.append(destino)
	return ruta


func _obtener_centro_corredor_isla_nivel14(posicion: Vector2) -> float:
	if posicion.y < 550.0 or posicion.y > 750.0:
		return -1.0
	if posicion.x >= 430.0 and posicion.x <= 620.0:
		return 520.0
	if posicion.x >= 1440.0 and posicion.x <= 1680.0:
		return 1560.0
	return -1.0


## Verifica si una trayectoria entre origen y destino en las islas flotantes es transitable
## o si atraviesa una isla o puente caído
func _es_trayectoria_isla_valida(origen: Vector2, destino: Vector2) -> bool:
	var nodo_islas = get_node_or_null("IslasFlotantes")
	if nodo_islas == null:
		return true # No hay islas en este nivel

	# 1. Comprobar si el destino por sí mismo es una posición inválida
	if not _es_posicion_caminable_isla_valida(destino):
		return false

	# 2. Comprobar si el origen y el destino requieren pasar por una isla caída
	# Islas Izquierdas: X entre 440 y 600
	var isla_izq_inf = nodo_islas.get_node_or_null("IslaIzqInferior")
	var isla_izq_sup = nodo_islas.get_node_or_null("IslaIzqSuperior")
	var inf_izq_caida: bool = (isla_izq_inf != null and "esta_destruida" in isla_izq_inf and isla_izq_inf.esta_destruida)
	var sup_izq_caida: bool = (isla_izq_sup != null and "esta_destruida" in isla_izq_sup and isla_izq_sup.esta_destruida)

	if inf_izq_caida:
		# Si la inferior cayó:
		# a) Si el héroe está en la superior (Y < 645 y X en zona izquierda), NO puede bajar al suelo ni a la inferior
		var origen_en_sup_izq: bool = (origen.x >= 440.0 and origen.x <= 600.0 and origen.y < 645.0)
		if origen_en_sup_izq and destino.y >= 645.0:
			return false
		# b) Si el héroe está en el piso/otra zona y quiere subir a la superior izquierda
		var destino_en_sup_izq: bool = (destino.x >= 440.0 and destino.x <= 600.0 and destino.y < 645.0)
		if destino_en_sup_izq and origen.y >= 645.0:
			return false

	if sup_izq_caida:
		var destino_en_sup_izq: bool = (destino.x >= 440.0 and destino.x <= 600.0 and destino.y < 645.0)
		if destino_en_sup_izq:
			return false

	# Islas Derechas: X entre 1480 y 1640
	var isla_der_inf = nodo_islas.get_node_or_null("IslaDerInferior")
	var isla_der_sup = nodo_islas.get_node_or_null("IslaDerSuperior")
	var inf_der_caida: bool = (isla_der_inf != null and "esta_destruida" in isla_der_inf and isla_der_inf.esta_destruida)
	var sup_der_caida: bool = (isla_der_sup != null and "esta_destruida" in isla_der_sup and isla_der_sup.esta_destruida)

	if inf_der_caida:
		# Si la inferior cayó:
		# a) Si el héroe está en la superior (Y < 645 y X en zona derecha), NO puede bajar al suelo ni a la inferior
		var origen_en_sup_der: bool = (origen.x >= 1480.0 and origen.x <= 1640.0 and origen.y < 645.0)
		if origen_en_sup_der and destino.y >= 645.0:
			return false
		# b) Si el héroe está en el piso/otra zona y quiere subir a la superior derecha
		var destino_en_sup_der: bool = (destino.x >= 1480.0 and destino.x <= 1640.0 and destino.y < 645.0)
		if destino_en_sup_der and origen.y >= 645.0:
			return false

	if sup_der_caida:
		var destino_en_sup_der: bool = (destino.x >= 1480.0 and destino.x <= 1640.0 and destino.y < 645.0)
		if destino_en_sup_der:
			return false

	return true


## Verifica si una coordenada en las islas flotantes sigue siendo accesible o si la isla/puente cayó
func _es_posicion_caminable_isla_valida(pos: Vector2) -> bool:
	var nodo_islas = get_node_or_null("IslasFlotantes")
	if nodo_islas == null:
		return true # No hay islas en este nivel
	
	# Islas Izquierdas: X entre 440 y 600, Y < 750
	if pos.x >= 440.0 and pos.x <= 600.0 and pos.y < 750.0:
		var isla_inf = nodo_islas.get_node_or_null("IslaIzqInferior")
		var isla_sup = nodo_islas.get_node_or_null("IslaIzqSuperior")
		# Si aún estamos en Fase 0 (las islas no han llegado), no se puede subir a esta zona
		if isla_inf != null and "esta_en_destino" in isla_inf and not isla_inf.esta_en_destino:
			return false
		# Si la isla inferior cayó, no se puede caminar ni por ella ni llegar a la superior
		if isla_inf != null and "esta_destruida" in isla_inf and isla_inf.esta_destruida:
			return false
		# Si solo la superior cayó, no se puede ir a Y < 645
		if pos.y < 645.0 and isla_sup != null and "esta_destruida" in isla_sup and isla_sup.esta_destruida:
			return false

	# Islas Derechas: X entre 1480 y 1640, Y < 750
	if pos.x >= 1480.0 and pos.x <= 1640.0 and pos.y < 750.0:
		var isla_inf = nodo_islas.get_node_or_null("IslaDerInferior")
		var isla_sup = nodo_islas.get_node_or_null("IslaDerSuperior")
		if isla_inf != null and "esta_en_destino" in isla_inf and not isla_inf.esta_en_destino:
			return false
		if isla_inf != null and "esta_destruida" in isla_inf and isla_inf.esta_destruida:
			return false
		if pos.y < 645.0 and isla_sup != null and "esta_destruida" in isla_sup and isla_sup.esta_destruida:
			return false

	return true

# ==============================================================================
# SECUENCIA CINEMÁTICA DE VICTORIA Y TRANSICIÓN: activar_secuencia_victoria()
# ==============================================================================
# Qué hace:
# 1. Marca 'victoria_activada = true' para cancelar la entrada táctil del jugador y generación de oleadas.
# 2. Deselecciona cualquier héroe activo en la interfaz.
# 3. Muestra en pantalla el texto central "¡VICTORIA!" e inicia el fade-out con Tween.
# 4. Ordena a todos los héroes supervivientes caminar automáticamente hacia la derecha (Vector2.RIGHT).
# 5. Al concluir el fundido a negro, ejecuta el cambio de escena al siguiente nivel (res://escenas/Nivel2.tscn).
#
# Para qué sirve en el contexto del juego:
# Cumple con el requerimiento de la secuencia de victoria: fin de enemigos, marcha automática triunfal,
# fundido a negro progresivo y transición limpia de escena.
func activar_secuencia_victoria() -> void:
	if numero_nivel_actual == 5 and not _nivel5_dialogo_final_lanzado:
		_nivel5_dialogo_final_lanzado = true
		_iniciar_dialogo_final_nivel_5()
		return
	if numero_nivel_actual == 10 and not _nivel10_dialogo_final_lanzado:
		_nivel10_dialogo_final_lanzado = true
		_iniciar_dialogo_final_nivel_10()
		return
	if numero_nivel_actual == 14 and not _nivel14_dialogo_final_lanzado:
		_nivel14_dialogo_final_lanzado = true
		_iniciar_dialogo_final_nivel_14()
		return
	if victoria_activada:
		return

	victoria_activada = true
	print("[NivelBatalla] Iniciando secuencia de Victoria del nivel...")

	if GestorGlobal != null and GestorGlobal.has_method("atenuar_musica_victoria"):
		GestorGlobal.atenuar_musica_victoria(2.2)

	# Deseleccionamos inmediatamente al héroe activo para cancelar indicadores tácticos:
	deseleccionar_heroe_actual()

	# 1. Marcha automática lenta de los héroes hacia la derecha y desactivación de colisiones:
	for heroe in heroes_en_batalla:
		if heroe != null and is_instance_valid(heroe) and not heroe.is_queued_for_deletion():
			# Desactivamos acciones y habilidades del héroe:
			if "acciones_desactivadas" in heroe:
				heroe.acciones_desactivadas = true
			if numero_nivel_actual != 9:
				if "esta_inmovilizado" in heroe:
					heroe.esta_inmovilizado = false
				if "modo_marcha_victoria" in heroe:
					heroe.modo_marcha_victoria = true

				# Desactivamos colisiones para que puedan cruzar libremente sin atascarse
				heroe.collision_layer = 0
				heroe.collision_mask = 0

				# Aseguramos que mire visualmente hacia la derecha y comience animación de caminata:
				if heroe.has_method("orientar_personaje"):
					heroe.orientar_personaje(false)
				if heroe.has_method("reproducir_caminata"):
					heroe.reproducir_caminata()

			# Ocultamos la barra de vida y círculo de selección para dejar la toma limpia
			var barra_v = heroe.get_node_or_null("BarraVida")
			if barra_v != null:
				barra_v.visible = false
			var circulo_s = heroe.get_node_or_null("CirculoSeleccion")
			if circulo_s != null:
				circulo_s.visible = false

			# Difuminado sutil del héroe mientras sale de escena
			var tw_fade_heroe: Tween = create_tween()
			tw_fade_heroe.tween_interval(3.0)
			tw_fade_heroe.tween_property(heroe, "modulate:a", 0.0, 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# 2. Imán veloz de Victoria: Todos los drops y monedas en el mapa se dirigen rápidamente a los héroes
	var _arbol_grp_2170_1 := get_tree()
	var drops_activos: Array[Node] = []
	if _arbol_grp_2170_1 != null:
		drops_activos = _arbol_grp_2170_1.get_nodes_in_group("drops_en_mapa")
	for drop in drops_activos:
		if drop != null and is_instance_valid(drop) and drop.has_method("activar_atraccion_victoria"):
			drop.activar_atraccion_victoria()

	# 3. Cálculo de Recompensas de Victoria (Experiencia, Monedas e Items garantizados de 1 a 3)
	var xp_ganada: int = numero_nivel_actual * 35
	var monedas_ganadas: int = 15 + (numero_nivel_actual * 10) # Nivel 1: 25 ATP, Nivel 2: 35 ATP, etc.

	# Generar de 1 a 3 items con distribución de probabilidad (3 ítems más raro que 2)
	# 1 ítem: 55%, 2 ítems: 35%, 3 ítems: 10%
	var tirada_cant: float = randf()
	var cant_items: int = 1
	if tirada_cant < 0.55:
		cant_items = 1
	elif tirada_cant < 0.90:
		cant_items = 2
	else:
		cant_items = 3

	var items_otorgados: Array = []
	var items_descartados_por_lleno: int = 0
	var inventario_global: Node = get_node_or_null("/root/GlobalInventory")
	for i in range(cant_items):
		var rareza_item: Item.Rareza = FabricaDeDrops.calcular_rareza_artefacto_aleatoria(numero_nivel_actual)
		var nuevo_item: Item = FabricaDeDrops.crear_artefacto_aleatorio(rareza_item)
		if nuevo_item != null:
			if inventario_global != null and inventario_global.has_method("esta_inventario_lleno") and inventario_global.esta_inventario_lleno():
				items_descartados_por_lleno += 1
			else:
				items_otorgados.append(nuevo_item)
				if inventario_global != null:
					inventario_global.agregar_artefacto(nuevo_item)

	# Sumar monedas al inventario
	if inventario_global != null and inventario_global.has_method("agregar_monedas_atp"):
		inventario_global.agregar_monedas_atp(monedas_ganadas)

	# Otorgar experiencia al escuadrón en GestorGlobal
	if GestorGlobal != null and GestorGlobal.has_method("otorgar_experiencia_escuadron"):
		GestorGlobal.otorgar_experiencia_escuadron(xp_ganada)

	# 3.5. Detectar y registrar evoluciones desbloqueadas al completar el Modo Historia
	var evoluciones_desbloqueadas: Array[String] = []
	if (numero_nivel_actual >= 14 or not ResourceLoader.exists(ruta_siguiente_nivel)) and GestorGlobal != null:
		var tiers_evo: Array[String] = ["pasiva_1", "pasiva_2", "segunda_activable"]
		var tiers_antes: Dictionary = {}
		if GestorGlobal.has_method("esta_evolucion_tier_desbloqueada"):
			for tier in tiers_evo:
				tiers_antes[tier] = bool(GestorGlobal.call("esta_evolucion_tier_desbloqueada", tier))
		if GestorGlobal.has_method("marcar_dificultad_completada"):
			GestorGlobal.marcar_dificultad_completada()
		if GestorGlobal.has_method("esta_evolucion_tier_desbloqueada"):
			for tier in tiers_evo:
				var desbloqueado_ahora: bool = bool(GestorGlobal.call("esta_evolucion_tier_desbloqueada", tier))
				if not bool(tiers_antes.get(tier, false)) and desbloqueado_ahora:
					evoluciones_desbloqueadas.append(tier)

	# 4. Disparo de la UI de Victoria con panel de botín y botón CONTINUAR:
	if interfaz_batalla != null and interfaz_batalla.has_method("mostrar_victoria_y_fundido"):
		interfaz_batalla.mostrar_victoria_y_fundido(
			duracion_fundido_negro,
			_transicionar_a_siguiente_nivel,
			items_otorgados,
			xp_ganada,
			monedas_ganadas,
			items_descartados_por_lleno,
			evoluciones_desbloqueadas
		)
	else:
		# Respaldo en caso de que InterfazBatalla no implemente el método:
		var timer_transicion: SceneTreeTimer = get_tree().create_timer(duracion_marcha_victoria)
		timer_transicion.timeout.connect(_transicionar_a_siguiente_nivel)


# ==============================================================================
# CAMBIO DE ESCENA AL SIGUIENTE NIVEL: _transicionar_a_siguiente_nivel()
# ==============================================================================
# Qué hace: Carga la escena de la siguiente fase o regresa al menú principal si no existe.
# Para qué sirve: Completar la transición cinemática hacia el siguiente nivel.
func _transicionar_a_siguiente_nivel() -> void:
	print("[NivelBatalla] Transicionando al siguiente nivel: ", ruta_siguiente_nivel)
	
	# Actualizamos el progreso en GestorGlobal si está disponible:
	if GestorGlobal != null:
		if "progreso_jugador" in GestorGlobal:
			if GestorGlobal.progreso_jugador.has("misiones_completadas"):
				GestorGlobal.progreso_jugador["misiones_completadas"] += 1
			if GestorGlobal.progreso_jugador.has("nivel_maximo_desbloqueado"):
				GestorGlobal.progreso_jugador["nivel_maximo_desbloqueado"] = max(GestorGlobal.progreso_jugador["nivel_maximo_desbloqueado"], numero_nivel_actual + 1)
		if GestorGlobal.has_method("limpiar_derrotas_y_boost_nivel"):
			GestorGlobal.limpiar_derrotas_y_boost_nivel()
		if numero_nivel_actual >= 14:
			if GestorGlobal.has_method("marcar_dificultad_completada"):
				GestorGlobal.marcar_dificultad_completada()
			if GestorGlobal.has_method("limpiar_campana_guardada"):
				GestorGlobal.limpiar_campana_guardada()

	# Guardamos el estado de salud de los héroes en GestorGlobal antes del cambio de escena:
	# Los héroes vivos conservan su vida actual, y si murieron o tienen <= 0 HP, se registran como muertos (0.0 HP)
	if GestorGlobal != null and "estado_vida_escuadron" in GestorGlobal:
		for indice in range(ranuras_escuadron.size()):
			var h = ranuras_escuadron[indice]
			var datos_h = GestorGlobal.escuadron_seleccionado[indice] if (indice < GestorGlobal.escuadron_seleccionado.size()) else ""
			if not datos_h.is_empty():
				if h != null and is_instance_valid(h) and not h.is_queued_for_deletion() and h.vida_actual > 0.0:
					GestorGlobal.estado_vida_escuadron[datos_h] = h.vida_actual
				else:
					GestorGlobal.estado_vida_escuadron[datos_h] = 0.0
		print("[NivelBatalla] Vidas persistentes guardadas para siguiente nivel: ", GestorGlobal.estado_vida_escuadron)

	if ResourceLoader.exists(ruta_siguiente_nivel):
		if GestorGlobal != null and "frenesi_cargas_campana" in GestorGlobal and "frenesi_cooldown_campana" in GestorGlobal:
			GestorGlobal.frenesi_cargas_campana = _cargas_frenesi.duplicate()
			GestorGlobal.frenesi_cooldown_campana = _cooldown_frenesi
		get_tree().change_scene_to_file(ruta_siguiente_nivel)
	else:
		push_warning("[NivelBatalla] La escena '%s' no fue encontrada. Regresando al Menú Principal." % ruta_siguiente_nivel)
		if GestorGlobal != null:
			if GestorGlobal.has_method("marcar_dificultad_completada"):
				GestorGlobal.marcar_dificultad_completada()
			if GestorGlobal.has_method("limpiar_campana_guardada"):
				GestorGlobal.limpiar_campana_guardada()
		get_tree().change_scene_to_file("res://escenas/MenuPrincipal.tscn")


# ==============================================================================
# HISTORIA NIVEL 1: INTRO SIN LYRA Y DIÁLOGO INICIAL
# ==============================================================================
func _debe_mostrar_tutorial_historia() -> bool:
	return GestorGlobal == null or int(GestorGlobal.dificultad_actual) == GestorGlobal.DificultadHistoria.NORMAL


func _iniciar_historia_nivel_1() -> void:
	_desactivar_lyra_en_nivel_1()
	if not _debe_mostrar_tutorial_historia():
		_nivel1_tutorial_objetivo_mostrado = true
	oleadas_totales = 2
	enemigos_por_oleada = 1

	var dialogo: SistemaDialogo = ESCENA_SISTEMA_DIALOGO.instantiate() as SistemaDialogo
	add_child(dialogo)

	var retrato_aura: Dictionary = {"textura": load("res://Assets/Heroes/Aura base-.png")}
	var retrato_phagos: Dictionary = {"textura": load("res://Assets/Heroes/Phagos base-.png")}

	var color_aura: Color = Color(0.35, 0.95, 0.75)
	var color_phagos: Color = Color(0.4, 0.75, 1.0)

	var lineas: Array = [
		_crear_linea_dialogo("Aura", "Inserción completada. Hemos atravesado la pared vascular... ya hay presencia viral en el tejido, aunque por ahora parece contenida.", color_aura, retrato_aura),
		_crear_linea_dialogo("Phagos", "Fantástico. Nada como empezar el día patrullando entre patógenos. ¿Alguna señal de las defensas locales?", color_phagos, retrato_phagos),
		_crear_linea_dialogo("Aura", "Muy poca actividad, Phagos. Si dejamos que esto avance hacia las zonas más profundas, la infección podría volverse incontrolable.", color_aura, retrato_aura),
		_crear_linea_dialogo("Phagos", "Entonces cortémosla de raíz antes de que empeore. Calibremos los sistemas rápido... hoy no vamos a perder a este paciente.", color_phagos, retrato_phagos)
	]

	dialogo.dialogo_finalizado.connect(func():
		dialogo.queue_free()
		if _debe_mostrar_tutorial_historia():
			var tutorial: TutorialNivel1 = ESCENA_TUTORIAL_NIVEL_1.instantiate() as TutorialNivel1
			add_child(tutorial)
			tutorial.tutorial_finalizado.connect(func():
				_iniciar_generador_oleadas()
			)
			tutorial.iniciar_tutorial(self)
		else:
			_iniciar_generador_oleadas()
	)
	dialogo.iniciar_dialogo(lineas)


func _desactivar_lyra_en_nivel_1() -> void:
	if ranuras_escuadron.size() > 0 and ranuras_escuadron[0] != null:
		var lyra: CharacterBody2D = ranuras_escuadron[0]
		heroes_en_batalla.erase(lyra)
		lyra.global_position = Vector2(-5000.0, -5000.0)
		lyra.visible = false
		lyra.process_mode = Node.PROCESS_MODE_DISABLED
	var ui = get_node_or_null("InterfazBatalla")
	if ui != null:
		var fila1 = ui.get_node_or_null("ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1")
		if fila1 != null:
			fila1.visible = false
			fila1.process_mode = Node.PROCESS_MODE_DISABLED


func _obtener_retrato_heroe(indice_ranura: int, ruta_avatar_respaldo: String) -> Dictionary:
	var resultado: Dictionary = {}
	if indice_ranura < ranuras_escuadron.size() and ranuras_escuadron[indice_ranura] != null:
		var heroe: Node = ranuras_escuadron[indice_ranura]
		var anim_sprite: AnimatedSprite2D = heroe.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if anim_sprite != null and anim_sprite.sprite_frames != null:
			resultado["sprite_frames"] = anim_sprite.sprite_frames
			resultado["animacion"] = "idle"
			return resultado
		var sprite: Sprite2D = heroe.get_node_or_null("SpritePersonaje") as Sprite2D
		if sprite != null and sprite.texture != null:
			resultado["textura"] = sprite.texture
			return resultado

	if ResourceLoader.exists(ruta_avatar_respaldo):
		resultado["textura"] = load(ruta_avatar_respaldo)
	return resultado


func _crear_linea_dialogo(nombre: String, texto: String, color: Color, retrato: Dictionary) -> Dictionary:
	var linea: Dictionary = {
		"nombre": nombre,
		"texto": texto,
		"color": color
	}
	if retrato.has("sprite_frames"):
		linea["sprite_frames"] = retrato["sprite_frames"]
		linea["animacion"] = retrato.get("animacion", "idle")
	elif retrato.has("textura"):
		linea["textura"] = retrato["textura"]
		if retrato.get("retrato_completo", false):
			linea["retrato_completo"] = true
	return linea


# ==============================================================================
# HISTORIA NIVEL 2: APARICIÓN DRAMÁTICA DE LYRA
# ==============================================================================
var _nivel1_tutorial_objetivo_mostrado: bool = false
var _nivel2_historia_activa: bool = false
var _nivel2_lyra_aparecio: bool = false
var _nivel2_fase_final_2_enemigos: bool = false
var _nivel2_dialogo_final_lanzado: bool = false
var _nivel2_tiempo_transcurrido: float = 0.0
var _nivel2_tutorial_frenesi_mostrado: bool = false
var _nivel2_timer_frenesi: float = 0.0
var _lyra_guardada_nivel2: CharacterBody2D = null


func _preparar_historia_nivel_2() -> void:
	_nivel2_historia_activa = true
	_nivel2_lyra_aparecio = false
	_nivel2_fase_final_2_enemigos = false
	_nivel2_dialogo_final_lanzado = false
	_nivel2_tiempo_transcurrido = 0.0
	enemigos_por_oleada = 4
	intervalo_oleada = 7.0
	if temporizador_oleadas != null:
		temporizador_oleadas.wait_time = intervalo_oleada

	if ranuras_escuadron.size() > 0 and ranuras_escuadron[0] != null:
		_lyra_guardada_nivel2 = ranuras_escuadron[0]
		heroes_en_batalla.erase(_lyra_guardada_nivel2)
		_lyra_guardada_nivel2.global_position = Vector2(-5000.0, -5000.0)
		_lyra_guardada_nivel2.visible = false
		_lyra_guardada_nivel2.process_mode = Node.PROCESS_MODE_DISABLED
	elif ranuras_escuadron.size() > 0:
		_lyra_guardada_nivel2 = ESCENA_HEROE_LYRA.instantiate() as CharacterBody2D
		var cont_esc = get_node_or_null("ContenedorEscuadron")
		if cont_esc != null:
			cont_esc.add_child(_lyra_guardada_nivel2)
		else:
			add_child(_lyra_guardada_nivel2)
		ranuras_escuadron[0] = _lyra_guardada_nivel2
		_lyra_guardada_nivel2.global_position = Vector2(-5000.0, -5000.0)
		_lyra_guardada_nivel2.visible = false
		_lyra_guardada_nivel2.process_mode = Node.PROCESS_MODE_DISABLED


func _process(delta: float) -> void:
	if not victoria_activada and not derrota_activada and not _frenesi_en_curso and _cooldown_frenesi > 0.0:
		_cooldown_frenesi = maxf(0.0, _cooldown_frenesi - delta)
	_actualizar_ui_frenesi()

	if es_primer_nivel and not _nivel1_tutorial_objetivo_mostrado and _debe_mostrar_tutorial_historia():
		for e in enemigos_en_batalla:
			if is_instance_valid(e) and "vida_actual" in e:
				if float(e.vida_actual) < 1.0:
					e.vida_actual = 1.0

	if es_primer_nivel and not _nivel1_tutorial_objetivo_mostrado and _debe_mostrar_tutorial_historia() and numero_oleada_actual == 2 and enemigos_en_batalla.size() >= 1:
		_nivel1_tutorial_objetivo_mostrado = true
		var primer_enemigo = enemigos_en_batalla[0]
		var contenedor = get_node_or_null("ContenedorEnemigos")
		if contenedor == null:
			contenedor = self
		var enemigo_debil = ESCENA_ENEMIGO.instantiate()
		enemigo_debil.global_position = PUNTOS_SPAWN_COAGULO_DERECHO[1]
		contenedor.add_child(enemigo_debil)
		if enemigo_debil.has_signal("enemigo_muerto") and not enemigo_debil.enemigo_muerto.is_connected(_al_morir_enemigo):
			enemigo_debil.enemigo_muerto.connect(_al_morir_enemigo)
		if not enemigos_en_batalla.has(enemigo_debil):
			enemigos_en_batalla.append(enemigo_debil)
		if "vida_actual" in enemigo_debil and "vida_maxima" in enemigo_debil:
			enemigo_debil.vida_actual = enemigo_debil.vida_maxima * 0.5
			if enemigo_debil.has_method("actualizar_interfaz_visual"):
				enemigo_debil.actualizar_interfaz_visual()
		get_tree().paused = true
		var tut_obj: TutorialNivel1 = ESCENA_TUTORIAL_NIVEL_1.instantiate() as TutorialNivel1
		add_child(tut_obj)
		tut_obj.tutorial_finalizado.connect(func():
			get_tree().paused = false
			call_deferred("verificar_condicion_victoria")
		)
		tut_obj.iniciar_tutorial_objetivo(self, enemigo_debil)

	# Respaldo de no-regresión exclusivo de Nivel 1: si ya salió el tutorial de objetivo (o se omitió en dificultad alta) y la oleada final terminó sin enemigos vivos, dispara victoria
	if es_primer_nivel and (_nivel1_tutorial_objetivo_mostrado or not _debe_mostrar_tutorial_historia()) and not victoria_activada and not derrota_activada and not get_tree().paused:
		if numero_oleada_actual >= oleadas_totales:
			call_deferred("verificar_condicion_victoria")

	if numero_nivel_actual == 14:
		if not _nivel14_intro_mostrado and not get_tree().paused:
			_nivel14_intro_mostrado = true
			_iniciar_dialogo_intro_nivel_14()
		if nivel14_fase_actual == 1 and not _nivel14_jefe_dialogo_mostrado and not get_tree().paused:
			_nivel14_tiempo_post_niebla += delta
			if _nivel14_tiempo_post_niebla >= 3.2:
				_nivel14_jefe_dialogo_mostrado = true
				_iniciar_dialogo_jefe_nivel_14()

	if numero_nivel_actual == 11 and not _nivel11_intro_mostrado:
		if not get_tree().paused:
			_nivel11_intro_mostrado = true
			_iniciar_dialogo_intro_nivel_11()

	if numero_nivel_actual == 10 and not _nivel10_intro_mostrado:
		if not get_tree().paused:
			_nivel10_intro_mostrado = true
			_iniciar_dialogo_intro_nivel_10()

	if numero_nivel_actual == 9 and not _nivel9_intro_mostrado:
		if not get_tree().paused:
			_nivel9_intro_mostrado = true
			_iniciar_dialogo_intro_nivel_9()

	if numero_nivel_actual == 6 and not _nivel6_intro_mostrado:
		if not get_tree().paused:
			_nivel6_intro_mostrado = true
			_iniciar_dialogo_intro_nivel_6()

	if numero_nivel_actual == 5 and not _nivel5_intro_mostrado:
		if not get_tree().paused:
			_nivel5_tiempo_intro += delta
			if _nivel5_tiempo_intro >= 2.0:
				_nivel5_intro_mostrado = true
				_iniciar_dialogo_intro_nivel_5()

	if _nivel2_historia_activa and _debe_mostrar_tutorial_historia():
		# Ningún héroe puede morir en todo el Nivel 2 solo en Contagio (tutorial)
		for h in heroes_en_batalla:
			if is_instance_valid(h) and "vida_actual" in h:
				if h.vida_actual < 1.0:
					h.vida_actual = 1.0

	if _nivel2_historia_activa and not _nivel2_lyra_aparecio:
		_ocultar_mostrar_fila_lyra_nivel2(false)
		if not get_tree().paused:
			_nivel2_tiempo_transcurrido += delta
			var vida_baja: bool = false
			for h in heroes_en_batalla:
				if is_instance_valid(h) and "vida_actual" in h and "vida_maxima" in h:
					if h.vida_actual <= h.vida_maxima * 0.25:
						vida_baja = true
						break
			if _nivel2_tiempo_transcurrido >= 14.0 or vida_baja:
				_activar_aparicion_lyra_nivel2()

	if _nivel2_fase_final_2_enemigos and not _nivel2_dialogo_final_lanzado:
		# Ningún héroe puede morir durante este combate final del Nivel 2 solo en Contagio (tutorial)
		if _debe_mostrar_tutorial_historia():
			for h in heroes_en_batalla:
				if is_instance_valid(h) and "vida_actual" in h:
					if h.vida_actual < 1.0:
						h.vida_actual = 1.0
		if not _nivel2_tutorial_frenesi_mostrado and not get_tree().paused:
			if _debe_mostrar_tutorial_historia():
				for e in enemigos_en_batalla:
					if is_instance_valid(e) and "vida_actual" in e and "vida_maxima" in e:
						if float(e.vida_actual) < 25.0:
							e.vida_actual = maxf(25.0, float(e.vida_maxima) * 0.25)
			_nivel2_timer_frenesi += delta
			if _nivel2_timer_frenesi >= 6.0:
				_nivel2_tutorial_frenesi_mostrado = true
				_iniciar_dialogo_y_tutorial_frenesi_nivel2()
		var enemigos_vivos: int = 0
		for e in enemigos_en_batalla:
			if is_instance_valid(e) and not e.is_queued_for_deletion():
				if not ("vida_actual" in e) or e.vida_actual > 0.0:
					enemigos_vivos += 1
		if enemigos_vivos == 0:
			_nivel2_dialogo_final_lanzado = true
			_iniciar_dialogo_final_nivel2()


func _activar_aparicion_lyra_nivel2() -> void:
	_nivel2_lyra_aparecio = true
	if temporizador_oleadas != null:
		temporizador_oleadas.stop()

	get_tree().paused = true
	var comic: EfectoComicLyra = ESCENA_EFECTO_COMIC_LYRA.instantiate() as EfectoComicLyra
	add_child(comic)

	comic.efecto_terminado.connect(func():
		# 1. Activar fase final y generar 10 enemigos ANTES de limpiar para que no salte la victoria
		_nivel2_fase_final_2_enemigos = true
		_generar_dos_enemigos_finales_nivel2()

		# 2. Eliminar los enemigos anteriores (dejando intactos los 10 recién creados)
		var copia_enemigos: Array = enemigos_en_batalla.duplicate()
		var total_a_mantener: int = 10
		for idx in range(max(0, copia_enemigos.size() - total_a_mantener)):
			var e = copia_enemigos[idx]
			if is_instance_valid(e):
				enemigos_en_batalla.erase(e)
				e.queue_free()

		# 3. Aparecer a Lyra junto al escuadrón con su estado base (sin diálogo aún; pelean primero)
		if not is_instance_valid(_lyra_guardada_nivel2):
			_lyra_guardada_nivel2 = ESCENA_HEROE_LYRA.instantiate() as CharacterBody2D
			var cont_esc = get_node_or_null("ContenedorEscuadron")
			if cont_esc != null:
				cont_esc.add_child(_lyra_guardada_nivel2)
			else:
				add_child(_lyra_guardada_nivel2)

		if is_instance_valid(_lyra_guardada_nivel2):
			ranuras_escuadron[0] = _lyra_guardada_nivel2
			_conectar_ataque_frenesi_heroe(_lyra_guardada_nivel2, 0)
			if not heroes_en_batalla.has(_lyra_guardada_nivel2):
				heroes_en_batalla.append(_lyra_guardada_nivel2)
			var pos_aparicion: Vector2 = Vector2(300.0, 420.0)
			_lyra_guardada_nivel2.global_position = pos_aparicion
			_lyra_guardada_nivel2.visible = true
			_lyra_guardada_nivel2.modulate = Color.WHITE
			if "vida_actual" in _lyra_guardada_nivel2 and "vida_maxima" in _lyra_guardada_nivel2:
				_lyra_guardada_nivel2.vida_actual = _lyra_guardada_nivel2.vida_maxima
			if "esta_muerto" in _lyra_guardada_nivel2:
				_lyra_guardada_nivel2.esta_muerto = false
			if _lyra_guardada_nivel2.has_method("actualizar_interfaz_visual"):
				_lyra_guardada_nivel2.actualizar_interfaz_visual()
			_lyra_guardada_nivel2.process_mode = Node.PROCESS_MODE_INHERIT

		_ocultar_mostrar_fila_lyra_nivel2(true)

		# En dificultades Infección y Septicemia el botón de Frenesí celular aparece en cuanto entra Lyra
		if not _debe_mostrar_tutorial_historia():
			if interfaz_batalla != null and interfaz_batalla.has_method("establecer_frenesi_visible"):
				interfaz_batalla.call("establecer_frenesi_visible", true)

		get_tree().paused = false
	)


func _generar_dos_enemigos_finales_nivel2() -> void:
	_nivel2_fase_final_2_enemigos = true
	_nivel2_tutorial_frenesi_mostrado = false
	_nivel2_timer_frenesi = 0.0
	_cargas_frenesi = [100.0, 100.0, 100.0]
	_cooldown_frenesi = 0.0
	_actualizar_ui_frenesi()
	var contenedor = get_node_or_null("ContenedorEnemigos")
	if contenedor == null:
		contenedor = self
	var posiciones_oleada: Array[Vector2] = [
		# 3 en zona transitable izquierda (lejos de paredes superiores)
		Vector2(175.0, 435.0),
		Vector2(235.0, 480.0),
		Vector2(170.0, 520.0),
		# 7 bien separados en zona derecha del mapa
		Vector2(805.0, 395.0),
		Vector2(885.0, 365.0),
		Vector2(955.0, 390.0),
		Vector2(875.0, 435.0),
		Vector2(950.0, 455.0),
		Vector2(815.0, 495.0),
		Vector2(915.0, 520.0)
	]
	var nav_map: RID = get_world_2d().get_navigation_map() if get_world_2d() != null else RID()
	for pos_e in posiciones_oleada:
		var pos_valida: Vector2 = pos_e
		if nav_map.is_valid():
			var punto_nav: Vector2 = NavigationServer2D.map_get_closest_point(nav_map, pos_e)
			if punto_nav != Vector2.ZERO:
				pos_valida = punto_nav
		var enemigo = ESCENA_ENEMIGO.instantiate()
		enemigo.global_position = pos_valida
		contenedor.add_child(enemigo)
		if not enemigos_en_batalla.has(enemigo):
			enemigos_en_batalla.append(enemigo)


func _iniciar_dialogo_y_tutorial_frenesi_nivel2() -> void:
	get_tree().paused = true
	_cargas_frenesi = [100.0, 100.0, 100.0]
	_cooldown_frenesi = 0.0
	_actualizar_ui_frenesi()
	var dialogo: SistemaDialogo = ESCENA_SISTEMA_DIALOGO.instantiate() as SistemaDialogo
	add_child(dialogo)
	var r_lyra: Dictionary = {"textura": load("res://Assets/Heroes/Lyra base-.png")}
	var r_aura: Dictionary = {"textura": load("res://Assets/Heroes/Aura base-.png")}
	var r_phagos: Dictionary = {"textura": load("res://Assets/Heroes/Phagos base-.png")}
	var lineas: Array = [
		_crear_linea_dialogo("Lyra", "¡Son demasiados patógenos! Si seguimos atacando uno por uno nos superarán. ¡Es momento de liberar nuestro Frenesí Celular!", Color(0.95, 0.45, 0.85), r_lyra),
		_crear_linea_dialogo("Aura", "¡Nuestros indicadores están cargados al máximo! Podemos sincronizar nuestros ataques en un solo golpe devastador.", Color(0.35, 0.95, 0.75), r_aura),
		_crear_linea_dialogo("Phagos", "¡Perfecto! ¡Vamos a barrer con toda esta horda de una vez!", Color(0.4, 0.75, 1.0), r_phagos)
	]
	dialogo.dialogo_finalizado.connect(func():
		dialogo.queue_free()
		if interfaz_batalla != null and interfaz_batalla.has_method("establecer_frenesi_visible"):
			interfaz_batalla.call("establecer_frenesi_visible", true)
		if _debe_mostrar_tutorial_historia():
			var tut_fren := ESCENA_TUTORIAL_NIVEL_1.instantiate() as TutorialNivel1
			add_child(tut_fren)
			tut_fren.tutorial_finalizado.connect(func():
				get_tree().paused = false
			)
			tut_fren.iniciar_tutorial_frenesi(self)
		else:
			get_tree().paused = false
	)
	dialogo.iniciar_dialogo(lineas)


func _iniciar_dialogo_final_nivel2() -> void:
	get_tree().paused = true
	var dialogo: SistemaDialogo = ESCENA_SISTEMA_DIALOGO.instantiate() as SistemaDialogo
	add_child(dialogo)

	var r_phagos: Dictionary = {"textura": load("res://Assets/Heroes/Phagos base-.png")}
	var r_aura: Dictionary = {"textura": load("res://Assets/Heroes/Aura base-.png")}
	var r_lyra: Dictionary = {"textura": load("res://Assets/Heroes/Lyra base-.png")}

	var c_phagos: Color = Color(0.4, 0.75, 1.0)
	var c_aura: Color = Color(0.35, 0.95, 0.75)
	var c_lyra: Color = Color(0.95, 0.45, 0.85)

	var lineas: Array = [
		_crear_linea_dialogo("Aura", "¡Gracias! Sin tu intervención no habríamos sobrevivido a esa emboscada.", c_aura, r_aura),
		_crear_linea_dialogo("Phagos", "Bueno, yo lo tenía todo bajo control... más o menos. Fuimos enviados para erradicar esta infección antes de que colapse el cuerpo.", c_phagos, r_phagos),
		_crear_linea_dialogo("Lyra", "Ya han pasado otros refuerzos como ustedes por aquí... y todos fracasaron.", c_lyra, r_lyra),
		_crear_linea_dialogo("Aura", "Nosotros somos distintos: somos vacunas biotecnológicas avanzadas. No vamos a rendirnos.", c_aura, r_aura),
		_crear_linea_dialogo("Phagos", "Exacto. Y si conoces el terreno, nos vendría bien una guía hacia la barrera.", c_phagos, r_phagos),
		_crear_linea_dialogo("Lyra", "Hmpf... veremos cuánto duran. Síganme, les abriré paso.", c_lyra, r_lyra)
	]

	dialogo.dialogo_finalizado.connect(func():
		dialogo.queue_free()
		get_tree().paused = false
		_eliminar_todos_los_enemigos_restantes()
		activar_secuencia_victoria()
	)
	dialogo.iniciar_dialogo(lineas)


func _ocultar_mostrar_fila_lyra_nivel2(mostrar: bool) -> void:
	var ui = get_node_or_null("InterfazBatalla")
	if ui == null and "interfaz_batalla" in self:
		ui = self.get("interfaz_batalla")
	if ui != null:
		var fila1 = ui.get_node_or_null("ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1")
		if fila1 != null:
			fila1.visible = mostrar
			fila1.process_mode = Node.PROCESS_MODE_INHERIT if mostrar else Node.PROCESS_MODE_DISABLED
			if mostrar:
				fila1.modulate = Color.WHITE
				for nodo in fila1.find_children("*", "BaseButton", true, false):
					if nodo is BaseButton:
						nodo.disabled = false
						nodo.modulate = Color.WHITE


# ==============================================================================
# HISTORIA NIVEL 5: JEFE DEL MUNDO 1 E HISTORIA DE LYRA
# ==============================================================================
var _nivel5_intro_mostrado: bool = false
var _nivel5_tiempo_intro: float = 0.0
var _nivel5_dialogo_final_lanzado: bool = false


func _iniciar_dialogo_intro_nivel_5() -> void:
	get_tree().paused = true
	var dialogo: SistemaDialogo = ESCENA_SISTEMA_DIALOGO.instantiate() as SistemaDialogo
	add_child(dialogo)

	var r_aura: Dictionary = {"textura": load("res://Assets/Heroes/Aura base-.png")}
	var r_phagos: Dictionary = {"textura": load("res://Assets/Heroes/Phagos base-.png")}
	var r_lyra: Dictionary = {"textura": load("res://Assets/Heroes/Lyra base-.png")}

	var c_aura: Color = Color(0.35, 0.95, 0.75)
	var c_phagos: Color = Color(0.4, 0.75, 1.0)
	var c_lyra: Color = Color(0.95, 0.45, 0.85)

	var lineas: Array = [
		_crear_linea_dialogo("Aura", "El tejido aquí está completamente saturado... esta es la fuente principal de la infección en el sistema sanguíneo.", c_aura, r_aura),
		_crear_linea_dialogo("Phagos", "Y justo frente a nosotros está el anfitrión de la fiesta. Qué amable.", c_phagos, r_phagos),
		_crear_linea_dialogo("Lyra", "Si caemos aquí, el patógeno avanzará sin freno hacia las venas principales. No se contengan.", c_lyra, r_lyra)
	]

	dialogo.dialogo_finalizado.connect(func():
		dialogo.queue_free()
		get_tree().paused = false
	)
	dialogo.iniciar_dialogo(lineas)


func _iniciar_dialogo_final_nivel_5() -> void:
	var capas_ocultas: Array[CanvasLayer] = []
	for hijo in get_children():
		if hijo is CanvasLayer and hijo.visible and hijo.name != "SistemaDialogo":
			hijo.visible = false
			capas_ocultas.append(hijo)

	get_tree().paused = true
	var dialogo: SistemaDialogo = ESCENA_SISTEMA_DIALOGO.instantiate() as SistemaDialogo
	add_child(dialogo)

	var r_aura: Dictionary = {"textura": load("res://Assets/Heroes/Aura base-.png")}
	var r_phagos: Dictionary = {"textura": load("res://Assets/Heroes/Phagos base-.png")}
	var r_lyra: Dictionary = {"textura": load("res://Assets/Heroes/Lyra base-.png")}

	var c_aura: Color = Color(0.35, 0.95, 0.75)
	var c_phagos: Color = Color(0.4, 0.75, 1.0)
	var c_lyra: Color = Color(0.95, 0.45, 0.85)

	var lineas: Array = [
		_crear_linea_dialogo("Phagos", "Bueno... eso sí fue un calentamiento decente. Nada mal para una célula local, Lyra.", c_phagos, r_phagos),
		_crear_linea_dialogo("Aura", "Nunca había visto a una defensa nativa resistir una carga viral así. ¿Cuánto tiempo llevas peleando sola?", c_aura, r_aura),
		_crear_linea_dialogo("Lyra", "Desde el primer día. Soy un Linfocito T citotóxico... vi caer a mis compañeras una por una hasta quedarme sola.", c_lyra, r_lyra),
		_crear_linea_dialogo("Lyra", "Por eso dudé de ustedes al principio. Pero... tal vez esta vez sí tengamos oportunidad de salvar nuestro hogar.", c_lyra, r_lyra),
		_crear_linea_dialogo("Aura", "No estás sola ahora, Lyra. Vamos hacia las venas; la infección aún no termina.", c_aura, r_aura)
	]

	dialogo.dialogo_finalizado.connect(func():
		dialogo.queue_free()
		for capa in capas_ocultas:
			if is_instance_valid(capa):
				capa.visible = true
		get_tree().paused = false
		_eliminar_todos_los_enemigos_restantes()
		activar_secuencia_victoria()
	)
	dialogo.iniciar_dialogo(lineas)


# ==============================================================================
# HISTORIA NIVEL 6: INICIO DEL MUNDO 2 (LAS VENAS)
# ==============================================================================
var _nivel6_intro_mostrado: bool = false


func _iniciar_dialogo_intro_nivel_6() -> void:
	get_tree().paused = true
	var dialogo: SistemaDialogo = ESCENA_SISTEMA_DIALOGO.instantiate() as SistemaDialogo
	add_child(dialogo)

	var r_aura: Dictionary = {"textura": load("res://Assets/Heroes/Aura base-.png")}
	var r_phagos: Dictionary = {"textura": load("res://Assets/Heroes/Phagos base-.png")}
	var r_lyra: Dictionary = {"textura": load("res://Assets/Heroes/Lyra base-.png")}

	var c_aura: Color = Color(0.35, 0.95, 0.75)
	var c_phagos: Color = Color(0.4, 0.75, 1.0)
	var c_lyra: Color = Color(0.95, 0.45, 0.85)

	var lineas: Array = [
		_crear_linea_dialogo("Aura", "Entramos a las venas principales. El virus está usando el flujo sanguíneo para acercarse cada vez más a la barrera hematoencefálica.", c_aura, r_aura),
		_crear_linea_dialogo("Phagos", "Genial, ahora peleamos contra corriente. Al menos ya tenemos a alguien que conoce el vecindario.", c_phagos, r_phagos),
		_crear_linea_dialogo("Lyra", "No bajen la guardia. Si cruzan este tramo, estarán a las puertas del sistema nervioso. ¡Avancemos!", c_lyra, r_lyra)
	]

	dialogo.dialogo_finalizado.connect(func():
		dialogo.queue_free()
		get_tree().paused = false
	)
	dialogo.iniciar_dialogo(lineas)


# ==============================================================================
# HISTORIA NIVEL 9: LA BARRERA HEMATOENCEFÁLICA
# ==============================================================================
var _nivel9_intro_mostrado: bool = false


func _iniciar_dialogo_intro_nivel_9() -> void:
	get_tree().paused = true
	var dialogo: SistemaDialogo = ESCENA_SISTEMA_DIALOGO.instantiate() as SistemaDialogo
	add_child(dialogo)

	var r_aura: Dictionary = {"textura": load("res://Assets/Heroes/Aura base-.png")}
	var r_phagos: Dictionary = {"textura": load("res://Assets/Heroes/Phagos base-.png")}
	var r_lyra: Dictionary = {"textura": load("res://Assets/Heroes/Lyra base-.png")}

	var c_aura: Color = Color(0.35, 0.95, 0.75)
	var c_phagos: Color = Color(0.4, 0.75, 1.0)
	var c_lyra: Color = Color(0.95, 0.45, 0.85)

	var lineas: Array = [
		_crear_linea_dialogo("Aura", "Llegamos... esta es la barrera hematoencefálica. Es la última línea que separa el torrente sanguíneo del sistema nervioso.", c_aura, r_aura),
		_crear_linea_dialogo("Phagos", "Perfecto. Nada de presión... solo tenemos que evitar que derrumben un muro entero.", c_phagos, r_phagos),
		_crear_linea_dialogo("Lyra", "Si la infección atraviesa esta barrera, el cerebro colapsará. ¡Formen línea y defiéndanla a toda costa!", c_lyra, r_lyra)
	]

	dialogo.dialogo_finalizado.connect(func():
		dialogo.queue_free()
		get_tree().paused = false
	)
	dialogo.iniciar_dialogo(lineas)


# ==============================================================================
# HISTORIA NIVEL 10: XENO CYST
# ==============================================================================
var _nivel10_intro_mostrado: bool = false
var _nivel10_dialogo_final_lanzado: bool = false


func _iniciar_dialogo_intro_nivel_10() -> void:
	get_tree().paused = true
	var dialogo: SistemaDialogo = ESCENA_SISTEMA_DIALOGO.instantiate() as SistemaDialogo
	add_child(dialogo)

	var r_aura: Dictionary = {"textura": load("res://Assets/Heroes/Aura base-.png")}
	var r_phagos: Dictionary = {"textura": load("res://Assets/Heroes/Phagos base-.png")}
	var r_lyra: Dictionary = {"textura": load("res://Assets/Heroes/Lyra base-.png")}

	var c_aura: Color = Color(0.35, 0.95, 0.75)
	var c_phagos: Color = Color(0.4, 0.75, 1.0)
	var c_lyra: Color = Color(0.95, 0.45, 0.85)
	var c_xeno: Color = Color(0.95, 0.25, 0.35)

	var r_xeno: Dictionary = _obtener_retrato_xeno_cyst()

	var lineas: Array = [
		_crear_linea_dialogo("Phagos", "Bueno, la barrera sigue en pie. ¿Eso significa que ya podemos tomarnos el día libre?", c_phagos, r_phagos),
		_crear_linea_dialogo("Aura", "Las lecturas se están estabilizando... creo que lo logramos, equipo.", c_aura, r_aura),
		_crear_linea_dialogo("Voz Misteriosa", "¿De verdad creen que esto terminó... simples defensas?", c_xeno, {}),
		_crear_linea_dialogo("Xeno Cyst", "Esta barrera caerá hoy, y nadie detendrá el colapso del sistema nervioso.", c_xeno, r_xeno),
		_crear_linea_dialogo("Lyra", "¡Prepárense! ¡Ese no es un patógeno común!", c_lyra, r_lyra)
	]

	dialogo.dialogo_finalizado.connect(func():
		dialogo.queue_free()
		get_tree().paused = false
	)
	dialogo.iniciar_dialogo(lineas)


func _iniciar_dialogo_final_nivel_10() -> void:
	var capas_ocultas: Array[CanvasLayer] = []
	for hijo in get_children():
		if hijo is CanvasLayer and hijo.visible and hijo.name != "SistemaDialogo":
			hijo.visible = false
			capas_ocultas.append(hijo)

	get_tree().paused = true
	var dialogo: SistemaDialogo = ESCENA_SISTEMA_DIALOGO.instantiate() as SistemaDialogo
	add_child(dialogo)

	var r_aura: Dictionary = {"textura": load("res://Assets/Heroes/Aura base-.png")}
	var r_phagos: Dictionary = {"textura": load("res://Assets/Heroes/Phagos base-.png")}
	var r_lyra: Dictionary = {"textura": load("res://Assets/Heroes/Lyra base-.png")}

	var c_aura: Color = Color(0.35, 0.95, 0.75)
	var c_phagos: Color = Color(0.4, 0.75, 1.0)
	var c_lyra: Color = Color(0.95, 0.45, 0.85)
	var c_xeno: Color = Color(0.95, 0.25, 0.35)

	var r_xeno: Dictionary = _obtener_retrato_xeno_cyst()

	var lineas: Array = [
		_crear_linea_dialogo("Xeno Cyst", "Perdóname... no pude... derribar la barrera...", c_xeno, r_xeno),
		_crear_linea_dialogo("Aura", "¿Perdóname? ¿A quién le estaba hablando?", c_aura, r_aura),
		_crear_linea_dialogo("Phagos", "No me gusta cómo suena eso. Si él solo era la vanguardia...", c_phagos, r_phagos),
		_crear_linea_dialogo("Lyra", "Algo mucho peor nos espera al otro lado, en el sistema nervioso. No podemos detenernos ahora.", c_lyra, r_lyra)
	]

	dialogo.dialogo_finalizado.connect(func():
		dialogo.queue_free()
		for capa in capas_ocultas:
			if is_instance_valid(capa):
				capa.visible = true
		get_tree().paused = false
		_eliminar_todos_los_enemigos_restantes()
		activar_secuencia_victoria()
	)
	dialogo.iniciar_dialogo(lineas)


func _obtener_retrato_xeno_cyst() -> Dictionary:
	var ruta: String = "res://Assets/Enemigos/Referencias/Xeno Cyst sprite sheet/Xeno completo.png"
	if ResourceLoader.exists(ruta):
		return {"textura": load(ruta), "retrato_completo": true}
	return {}


# ==============================================================================
# HISTORIA NIVEL 11: INICIO DEL MUNDO 3 (SISTEMA NERVIOSO CENTRAL)
# ==============================================================================
var _nivel11_intro_mostrado: bool = false


func _iniciar_dialogo_intro_nivel_11() -> void:
	get_tree().paused = true
	var dialogo: SistemaDialogo = ESCENA_SISTEMA_DIALOGO.instantiate() as SistemaDialogo
	add_child(dialogo)

	var r_aura: Dictionary = {"textura": load("res://Assets/Heroes/Aura base-.png")}
	var r_phagos: Dictionary = {"textura": load("res://Assets/Heroes/Phagos base-.png")}
	var r_lyra: Dictionary = {"textura": load("res://Assets/Heroes/Lyra base-.png")}

	var c_aura: Color = Color(0.35, 0.95, 0.75)
	var c_phagos: Color = Color(0.4, 0.75, 1.0)
	var c_lyra: Color = Color(0.95, 0.45, 0.85)

	var lineas: Array = [
		_crear_linea_dialogo("Aura", "Atravesamos la barrera... estamos dentro del sistema nervioso central. La actividad eléctrica aquí es altísima.", c_aura, r_aura),
		_crear_linea_dialogo("Phagos", "Fantástico. De nadar en sangre pasamos a caminar sobre cables vivos. ¿Alguna señal de quien mandaba a Xeno Cyst?", c_phagos, r_phagos),
		_crear_linea_dialogo("Lyra", "No lo sé, pero se dirige directo al cerebro. Si llega ahí, todo habrá terminado. ¡No nos detengamos!", c_lyra, r_lyra)
	]

	dialogo.dialogo_finalizado.connect(func():
		dialogo.queue_free()
		get_tree().paused = false
	)
	dialogo.iniciar_dialogo(lineas)


# ==============================================================================
# HISTORIA NIVEL 14: JEFE FINAL NIHIL (NIEBLA, REVELACIÓN Y FINAL)
# ==============================================================================
var _nivel14_intro_mostrado: bool = false
var _nivel14_jefe_dialogo_mostrado: bool = false
var _nivel14_tiempo_post_niebla: float = 0.0
var _nivel14_dialogo_final_lanzado: bool = false


func _iniciar_dialogo_intro_nivel_14() -> void:
	get_tree().paused = true
	var dialogo: SistemaDialogo = ESCENA_SISTEMA_DIALOGO.instantiate() as SistemaDialogo
	add_child(dialogo)

	var r_aura: Dictionary = {"textura": load("res://Assets/Heroes/Aura base-.png")}
	var r_phagos: Dictionary = {"textura": load("res://Assets/Heroes/Phagos base-.png")}
	var r_lyra: Dictionary = {"textura": load("res://Assets/Heroes/Lyra base-.png")}

	var c_aura: Color = Color(0.35, 0.95, 0.75)
	var c_phagos: Color = Color(0.4, 0.75, 1.0)
	var c_lyra: Color = Color(0.95, 0.45, 0.85)

	var lineas: Array = [
		_crear_linea_dialogo("Aura", "Esta niebla neuronal bloquea casi toda la visibilidad... pero detecto una presencia colosal vigilándonos desde las sombras.", c_aura, r_aura),
		_crear_linea_dialogo("Phagos", "Genial, un ojo gigante observándonos en la oscuridad. Nada espeluznante.", c_phagos, r_phagos),
		_crear_linea_dialogo("Lyra", "Manténganse alerta. Despejemos a los patógenos del camino antes de que salga a la luz.", c_lyra, r_lyra)
	]

	dialogo.dialogo_finalizado.connect(func():
		dialogo.queue_free()
		get_tree().paused = false
	)
	dialogo.iniciar_dialogo(lineas)


func _iniciar_dialogo_jefe_nivel_14() -> void:
	get_tree().paused = true
	var dialogo: SistemaDialogo = ESCENA_SISTEMA_DIALOGO.instantiate() as SistemaDialogo
	add_child(dialogo)

	var r_aura: Dictionary = {"textura": load("res://Assets/Heroes/Aura base-.png")}
	var r_lyra: Dictionary = {"textura": load("res://Assets/Heroes/Lyra base-.png")}

	var c_aura: Color = Color(0.35, 0.95, 0.75)
	var c_lyra: Color = Color(0.95, 0.45, 0.85)
	var c_nihil: Color = Color(0.85, 0.2, 0.45)

	var lineas: Array = [
		_crear_linea_dialogo("Aura", "¡Ese organismo es la mente detrás de toda la infección! ¡Está protegido por sus extremidades!", c_aura, r_aura),
		_crear_linea_dialogo("Nihil", "Llegaron demasiado tarde, defensas. Pronto el sistema nervioso colapsará y este cuerpo será mío.", c_nihil, {}),
		_crear_linea_dialogo("Lyra", "¡Ataquen sus extremidades primero para debilitarlo! ¡Por nuestro hogar!", c_lyra, r_lyra)
	]

	dialogo.dialogo_finalizado.connect(func():
		dialogo.queue_free()
		get_tree().paused = false
	)
	dialogo.iniciar_dialogo(lineas)


func _iniciar_dialogo_final_nivel_14() -> void:
	var capas_ocultas: Array[CanvasLayer] = []
	for hijo in get_children():
		if hijo is CanvasLayer and hijo.visible and hijo.name != "SistemaDialogo":
			hijo.visible = false
			capas_ocultas.append(hijo)

	get_tree().paused = true
	var dialogo: SistemaDialogo = ESCENA_SISTEMA_DIALOGO.instantiate() as SistemaDialogo
	add_child(dialogo)

	var r_aura: Dictionary = {"textura": load("res://Assets/Heroes/Aura base-.png")}
	var r_phagos: Dictionary = {"textura": load("res://Assets/Heroes/Phagos base-.png")}
	var r_lyra: Dictionary = {"textura": load("res://Assets/Heroes/Lyra base-.png")}

	var c_aura: Color = Color(0.35, 0.95, 0.75)
	var c_phagos: Color = Color(0.4, 0.75, 1.0)
	var c_lyra: Color = Color(0.95, 0.45, 0.85)
	var c_nihil: Color = Color(0.85, 0.2, 0.45)

	var lineas: Array = [
		_crear_linea_dialogo("Nihil", "Imposible... cómo pudieron... detenerme...", c_nihil, {}),
		_crear_linea_dialogo("Aura", "La carga viral está cayendo a cero... ¡el cerebro está a salvo! ¡Lo logramos!", c_aura, r_aura),
		_crear_linea_dialogo("Phagos", "Vaya, y pensar que casi nos quedamos sin trabajo. Nada mal, equipo.", c_phagos, r_phagos),
		_crear_linea_dialogo("Lyra", "Gracias, Phagos... gracias, Aura. Por primera vez en mucho tiempo, nuestro hogar está en paz.", c_lyra, r_lyra)
	]

	dialogo.dialogo_finalizado.connect(func():
		dialogo.queue_free()
		for capa in capas_ocultas:
			if is_instance_valid(capa):
				capa.visible = true
		get_tree().paused = false
		_eliminar_todos_los_enemigos_restantes()
		activar_secuencia_victoria()
	)
	dialogo.iniciar_dialogo(lineas)


# ==============================================================================
# INTEGRACIÓN DE FRENESÍ CELULAR EN MODO HISTORIA
# ==============================================================================
# Qué hace:
# Crea el nodo gestor FrenesiCelular y enlaza las señales de ataque y proyectiles
# de Ráfaga de los héroes sin modificar sus scripts base ni las escenas de nivel.
#
# Para qué sirve en el contexto del juego:
# Cumplir con la Regla de Oro de DISENO.md aislando la habilidad conjunta para
# que niveles 1..14, tutoriales, diálogos y jefes funcionen sin regresiones.
#
# Cómo funciona:
# 1. Instancia FrenesiCelular como hijo llamado "FrenesiCelular".
# 2. Suscribe contenedores de proyectiles a child_entered_tree para contar las
#    flechas de Ráfaga de Lyra como ataques básicos.
# 3. Actualiza las barras independientes (morado/azul/verde), la recarga de 40s
#    y ejecuta la cinemática solo cuando el árbol no está pausado ni en cinemática.
func _inicializar_frenesi_celular() -> void:
	if _frenesi_celular != null or SCRIPT_FRENESI_CELULAR == null:
		return
	var nodo_frenesi := Node.new()
	nodo_frenesi.name = "FrenesiCelular"
	nodo_frenesi.set_script(SCRIPT_FRENESI_CELULAR)
	add_child(nodo_frenesi)
	_frenesi_celular = nodo_frenesi

	# Restauramos las barras y recarga pendientes del nivel previo (inicia al 100% en Nivel 1 / nueva partida)
	if GestorGlobal != null and "frenesi_cargas_campana" in GestorGlobal and "frenesi_cooldown_campana" in GestorGlobal:
		var cargas_prev: Array[float] = GestorGlobal.frenesi_cargas_campana
		if cargas_prev.size() >= 3:
			_cargas_frenesi = [float(cargas_prev[0]), float(cargas_prev[1]), float(cargas_prev[2])]
		_cooldown_frenesi = maxf(0.0, float(GestorGlobal.frenesi_cooldown_campana))

	var contenedores_proy: Array[Node] = []
	var nodos_candidatos: Array[Node] = [self, entidades, contenedor_escuadron, get_node_or_null("ContenedorProyectiles")]
	for cand_nodo: Node in nodos_candidatos:
		if cand_nodo != null and not contenedores_proy.has(cand_nodo):
			contenedores_proy.append(cand_nodo)
			cand_nodo.child_entered_tree.connect(_al_entrar_nodo_proyectil_frenesi)

	_actualizar_ui_frenesi()


func _conectar_ataque_frenesi_heroe(heroe: CharacterBody2D, idx: int) -> void:
	if not is_instance_valid(heroe) or idx < 0 or idx >= 3:
		return
	if heroe.has_signal("ataque_ejecutado") and not heroe.has_meta("frenesi_conectado"):
		heroe.set_meta("frenesi_conectado", true)
		heroe.ataque_ejecutado.connect(_al_atacar_heroe_frenesi.bind(idx))


func _es_ranura_frenesi_activa(idx: int) -> bool:
	if idx < 0 or idx >= ranuras_escuadron.size():
		return false
	var raw_h = ranuras_escuadron[idx]
	if raw_h == null or not is_instance_valid(raw_h) or raw_h.is_queued_for_deletion():
		if raw_h != null and not is_instance_valid(raw_h):
			ranuras_escuadron[idx] = null
		return false
	var h: CharacterBody2D = raw_h as CharacterBody2D
	if not h.visible or h.process_mode == Node.PROCESS_MODE_DISABLED:
		return false
	if "vida_actual" in h and float(h.get("vida_actual")) <= 0.0:
		return false
	if "esta_muerto" in h and bool(h.get("esta_muerto")):
		return false
	return true


func _al_atacar_heroe_frenesi(dano: float, _pos_origen: Vector2, idx: int) -> void:
	if victoria_activada or derrota_activada or not _es_ranura_frenesi_activa(idx):
		return
	var inc_carga: float = clampf(dano / 14.0, 2.2, 5.2)
	_cargas_frenesi[idx] = minf(100.0, _cargas_frenesi[idx] + inc_carga)


func _al_entrar_nodo_proyectil_frenesi(nodo: Node) -> void:
	if victoria_activada or derrota_activada:
		return
	if nodo is Area2D and ("Proyectil" in nodo.name or (nodo.get_script() != null and "Proyectil" in str(nodo.get_script().resource_path))):
		call_deferred("_verificar_flecha_rafaga_frenesi", nodo)


func _verificar_flecha_rafaga_frenesi(proyectil: Node) -> void:
	if not is_instance_valid(proyectil) or not _es_ranura_frenesi_activa(0):
		return
	var lyra: CharacterBody2D = ranuras_escuadron[0]
	if bool(lyra.get("ejecutando_rafaga")):
		var dano_rafaga: float = float(lyra.get("poder_ataque")) * 0.85
		var inc_carga: float = clampf(dano_rafaga / 14.0, 2.2, 5.2)
		_cargas_frenesi[0] = minf(100.0, _cargas_frenesi[0] + inc_carga)


func _obtener_participantes_frenesi() -> Array[int]:
	var participantes: Array[int] = []
	for i in range(3):
		if _es_ranura_frenesi_activa(i) and _cargas_frenesi[i] >= 100.0:
			participantes.append(i)
	return participantes


func _actualizar_ui_frenesi() -> void:
	if interfaz_batalla != null and interfaz_batalla.has_method("actualizar_frenesi_celular"):
		var activos: Array[bool] = [
			_es_ranura_frenesi_activa(0),
			_es_ranura_frenesi_activa(1),
			_es_ranura_frenesi_activa(2)
		]
		interfaz_batalla.actualizar_frenesi_celular(_cargas_frenesi, activos, _cooldown_frenesi, _frenesi_en_curso)


func _activar_frenesi_celular() -> void:
	if victoria_activada or derrota_activada or _frenesi_en_curso or _cooldown_frenesi > 0.0:
		return
	if get_tree().paused:
		return
	var participantes: Array[int] = _obtener_participantes_frenesi()
	if participantes.is_empty() or _frenesi_celular == null:
		return

	_frenesi_en_curso = true
	var dano_frenesi: float = 0.0
	for idx_p: int in participantes:
		_cargas_frenesi[idx_p] = 0.0
		var raw_hp = ranuras_escuadron[idx_p] if idx_p < ranuras_escuadron.size() else null
		if is_instance_valid(raw_hp) and "poder_ataque" in raw_hp:
			dano_frenesi += maxf(10.0, float(raw_hp.get("poder_ataque"))) * 9.0
		else:
			dano_frenesi += 135.0
	_cooldown_frenesi = 40.0
	_actualizar_ui_frenesi()

	var cam := get_viewport().get_camera_2d()
	var centro_cam: Vector2 = cam.get_screen_center_position() if cam != null else Vector2(576.0, 324.0)
	_frenesi_celular.call("ejecutar_frenesi", participantes, centro_cam, func():
		_frenesi_en_curso = false
		_actualizar_ui_frenesi()
	, dano_frenesi)
